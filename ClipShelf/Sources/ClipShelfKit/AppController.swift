import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

/// Takes keyboard input without activating the app, so the target app stays in front.
final class HistoryPanel: NSPanel {
    var onKey: (NSEvent) -> Bool = { _ in false }
    override var canBecomeKey: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, onKey(event) { return }
        super.sendEvent(event)
    }
}

/// Lets the first click work while the panel is not key.
private final class ClickThroughView: NSHostingView<HistoryView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
public final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private let store = HistoryStore(folder: HistoryStore.defaultFolder)
    private lazy var model = PanelModel(store: store)
    private let pasteboard = NSPasteboard.general
    private lazy var lastChange = pasteboard.changeCount
    private var statusItem: NSStatusItem!
    private var panel: HistoryPanel!
    private var hotKey: HotKey?
    private var timer: Timer?
    private var paused = false
    private var recognizing = false
    private var hover = HoverTracker()
    private var hoverTimer: Timer?
    private var hoverEnabled = UserDefaults.standard.object(forKey: "openOnHover") as? Bool ?? true
    private var isOpen = false

    public func applicationDidFinishLaunching(_ notification: Notification) {
        makeStatusItem()
        makeEditMenu()
        makePanel()
        hotKey = HotKey(keyCode: kVK_ANSI_V, modifiers: controlKey | cmdKey) { [weak self] in
            MainActor.assumeIsolated { self?.togglePanel() }
        }
        _ = lastChange
        timer = every(0.5) { [weak self] in self?.poll() }
        updateHoverTimer()
        enableLoginItemOnce()
        recognizeNext()
    }

    // MARK: Start at login

    /// Turned on at the first start of the installed copy; afterwards the user's choice stands.
    private func enableLoginItemOnce() {
        let key = "loginItemConfigured"
        guard Bundle.main.bundlePath.hasPrefix("/Applications/"), !UserDefaults.standard.bool(forKey: key) else { return }
        if (try? SMAppService.mainApp.register()) != nil { UserDefaults.standard.set(true, forKey: key) }
    }

    @objc private func toggleLoginItem() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try service.register()
            }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    private func every(_ interval: TimeInterval, _ run: @escaping @MainActor () -> Void) -> Timer {
        let timer = Timer(timeInterval: interval, repeats: true) { _ in MainActor.assumeIsolated { run() } }
        timer.tolerance = interval / 5
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }

    // MARK: Capture

    private func poll() {
        let change = pasteboard.changeCount
        guard change != lastChange else { return }
        lastChange = change
        guard !paused else { return }
        let app = NSWorkspace.shared.frontmostApplication?.localizedName
        guard let clip = Clipboard.read(pasteboard, sourceApp: app) else { return }
        store.add(clip)
        model.repairSelection()
        recognizeNext()
    }

    /// Processes pending pictures and documents one at a time, off the main thread.
    private func recognizeNext() {
        guard !recognizing, let item = store.items.first(where: \.needsRecognition),
              let url = item.documentPath.map({ URL(fileURLWithPath: $0) }) ?? store.imageURL(for: item) else { return }
        let isDocument = item.documentPath != nil
        recognizing = true
        Task {
            let text = await Task.detached(priority: .utility) {
                (try? isDocument ? DocumentText.extract(url) : TextRecognizer.recognize(url)) ?? ""
            }.value
            store.setRecognizedText(text, for: item.id)
            model.repairSelection()
            recognizing = false
            recognizeNext()
        }
    }

    // MARK: Panel

    private func makePanel() {
        panel = HistoryPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        // Opened by hover, the panel takes the keyboard only after a click in the search field.
        panel.becomesKeyOnlyIfNeeded = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = ClickThroughView(rootView: HistoryView(model: model))
        panel.delegate = self
        panel.onKey = { [weak self] in self?.handleKey($0) ?? false }
        model.onPaste = { [weak self] in self?.paste($0, asText: $1) }
    }

    @objc private func togglePanel() {
        if isOpen, panel.isKeyWindow { return hidePanel() }
        if !isOpen {
            let mouse = NSEvent.mouseLocation
            guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
            else { return }
            show(on: screen, centerX: screen.notch?.midX ?? screen.visibleFrame.midX)
        }
        panel.makeKeyAndOrderFront(nil)
        model.focusSearch()
    }

    private func show(on screen: NSScreen, centerX: CGFloat) {
        poll()
        isOpen = true
        model.open()
        let frame = PanelPlacement.frame(centerX: centerX, visible: screen.visibleFrame, notch: screen.notch)
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()
        // Next pass of the run loop, so the collapsed state is drawn before it grows.
        DispatchQueue.main.async { [self] in if isOpen { model.expanded = true } }
        // The shadow follows the drawn shape, so it is added when the panel has its final size.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [self] in
            guard isOpen else { return }
            panel.hasShadow = true
            // After a quick reopening the shadow may already be there, in the size of an unfinished animation.
            panel.invalidateShadow()
        }
    }

    private func hidePanel(animated: Bool = true) {
        guard isOpen else { return }
        isOpen = false
        hover.disarm()
        model.close()
        panel.hasShadow = false
        guard animated else { return panel.orderOut(nil) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [self] in
            if !isOpen { panel.orderOut(nil) }
        }
    }

    public func windowDidResignKey(_ notification: Notification) { hidePanel() }

    // MARK: Hover

    private func updateHoverTimer() {
        hoverTimer?.invalidate()
        hoverTimer = hoverEnabled ? every(0.1) { [weak self] in self?.trackPointer() } : nil
    }

    private func trackPointer() {
        let mouse = NSEvent.mouseLocation
        func hit(_ rect: CGRect?) -> Bool { rect.map { PanelPlacement.isOnTrigger(mouse, $0) } ?? false }

        let notchScreen = NSScreen.screens.first { hit($0.notch) }
        let icon = statusItem.button?.window
        let onIcon = hit(icon?.frame)
        // A key panel is being typed in: it closes on Esc or a click elsewhere.
        let onPanel = isOpen && (panel.isKeyWindow || PanelPlacement.isOnPanel(mouse, panel.frame))
        if !isOpen, NSEvent.pressedMouseButtons != 0 { return }

        switch hover.update(
            onTrigger: notchScreen != nil || onIcon, onPanel: onPanel, isOpen: isOpen,
            now: ProcessInfo.processInfo.systemUptime) {
        case .none: break
        case .close: hidePanel()
        case .open:
            if let screen = notchScreen, let notch = screen.notch {
                show(on: screen, centerX: notch.midX)
            } else if let icon, let screen = icon.screen {
                show(on: screen, centerX: icon.frame.midX)
            }
        }
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags
        switch Int(event.keyCode) {
        case kVK_Escape: hidePanel()
        case kVK_UpArrow: model.move(-1)
        case kVK_DownArrow: model.move(1)
        case kVK_Return, kVK_ANSI_KeypadEnter:
            if let item = model.selected { paste(item, asText: flags.contains(.option)) }
        case kVK_Delete where flags.contains(.command): model.deleteSelected()
        default: return false
        }
        return true
    }

    // MARK: Paste

    private func paste(_ item: ClipItem, asText: Bool) {
        guard Clipboard.write(item, asText: asText, imageURL: store.imageURL(for: item), to: pasteboard) else {
            model.message = asText ? "No text here, or it is still being read." : "The file was deleted or moved."
            return
        }
        lastChange = pasteboard.changeCount
        store.moveToTop(item.id)
        guard AXIsProcessTrusted() else {
            model.message = "Copied. Press ⌘V, or allow ClipShelf in Accessibility to paste automatically."
            askForAccessibility()
            return
        }
        hidePanel(animated: false)
        // Give the target app time to regain keyboard focus.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let source = CGEventSource(stateID: .combinedSessionState)
            for down in [true, false] {
                let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: down)
                event?.flags = .maskCommand
                event?.post(tap: .cghidEventTap)
            }
        }
    }

    /// Only the system prompt: opening System Settings during a paste would take the focus from the target app.
    private func askForAccessibility() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    /// macOS may not show the prompt again, so the menu item opens the list too.
    @objc private func openAccessibilitySettings() {
        askForAccessibility()
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    // MARK: Menus

    private func makeStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "clipboard", accessibilityDescription: "ClipShelf")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    public func menuWillOpen(_ menu: NSMenu) {
        hidePanel(animated: false)
        hover.disarm()
    }

    public func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector?, target: AnyObject? = nil) {
            menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = target ?? self
        }
        add(hotKey == nil ? "Open History (⌃⌘V is taken)" : "Open History (⌃⌘V)", #selector(togglePanel))
        add(paused ? "Resume Recording" : "Pause Recording", #selector(togglePause))
        add("Open on Hover", #selector(toggleHover))
        menu.items.last?.state = hoverEnabled ? .on : .off
        add("Start at Login", #selector(toggleLoginItem))
        menu.items.last?.state = SMAppService.mainApp.status == .enabled ? .on : .off
        if !AXIsProcessTrusted() { add("Allow Automatic Paste…", #selector(openAccessibilitySettings)) }
        menu.addItem(.separator())
        add("Clear History…", #selector(clearHistory))
        add("Quit", #selector(NSApplication.terminate(_:)), target: NSApp)
    }

    @objc private func togglePause() {
        paused.toggle()
        statusItem.button?.appearsDisabled = paused
    }

    @objc private func toggleHover() {
        hoverEnabled.toggle()
        UserDefaults.standard.set(hoverEnabled, forKey: "openOnHover")
        updateHoverTimer()
    }

    @objc private func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "Clear all history?"
        alert.informativeText = "This cannot be undone. The files you copied stay where they are."
        alert.addButton(withTitle: "Clear").hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { store.clear() }
    }

    /// Never shown, but makes ⌘A/⌘C/⌘V work in the search field.
    private func makeEditMenu() {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let main = NSMenu()
        main.addItem(NSMenuItem())
        let holder = NSMenuItem()
        holder.submenu = edit
        main.addItem(holder)
        NSApp.mainMenu = main
    }
}

extension NSScreen {
    /// The area behind the camera housing, if this display has one.
    var notch: CGRect? {
        guard let left = auxiliaryTopLeftArea, let right = auxiliaryTopRightArea, right.minX > left.maxX else { return nil }
        return CGRect(x: left.maxX, y: frame.maxY - safeAreaInsets.top, width: right.minX - left.maxX, height: safeAreaInsets.top)
    }
}
