import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

@MainActor
public final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private let store = PreferencesStore()
    private let live = LiveState()
    private let levels = SystemLevels()
    private let engine = TouchEngine()
    private let overlay = LevelOverlay()
    private var travel: Travel?
    private var trackSwitch = TrackSwitch()
    private var spotify = SpotifyState()
    private var statusItem: NSStatusItem!
    private var window: NSWindow?
    private var hotKey: HotKey?
    private var timers: [Timer] = []

    public func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left", accessibilityDescription: "Kromka")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        hotKey = HotKey(keyCode: kVK_ANSI_K, modifiers: controlKey | optionKey | cmdKey) { [weak self] in
            MainActor.assumeIsolated { self?.togglePause() }
        }
        store.onChange = { [weak self] in self?.apply($0) }
        live.requestAccess = { [weak self] in self?.requestAccess() }
        live.toggleLogin = { [weak self] in self?.toggleLogin() }
        engine.onEvent = { [weak self] in self?.handle($0) }
        engine.onContacts = { [weak self] in self?.live.fingers = $0 }
        apply(store.value)
        engine.start()
        enableLoginItemOnce()
        refresh()

        // Picks up a new permission and connected or removed trackpads.
        every(10) { [weak self] in
            self?.engine.restartIfTrackpadsChanged()
            self?.refresh()
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appQuit), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        // Without deliverImmediately macOS holds the reports back until the app is active, and Kromka almost never is.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(playerReported), name: Track.reportName, object: nil, suspensionBehavior: .deliverImmediately)

        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: "welcomed") {
            defaults.set(true, forKey: "welcomed")
            openSettings()
        }
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openSettings()
        return false
    }

    public func applicationWillTerminate(_ notification: Notification) { engine.stop() }

    private func every(_ interval: TimeInterval, _ run: @escaping @MainActor () -> Void) {
        let timer = Timer(timeInterval: interval, repeats: true) { _ in MainActor.assumeIsolated { run() } }
        timer.tolerance = interval / 5
        RunLoop.main.add(timer, forMode: .common)
        timers.append(timer)
    }

    /// Touch delivery can stop after sleep, so start over once the hardware has settled.
    @objc private func didWake() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [self] in
            finish()
            engine.start()
        }
    }

    private func apply(_ preferences: Preferences) {
        engine.configure(edges: preferences.activeEdges, strip: preferences.strip)
        statusItem.button?.appearsDisabled = !preferences.enabled
    }

    private func refresh() {
        engine.blocker.startIfAllowed()
        // Assign only real changes: every assignment redraws the window.
        let allowed = AXIsProcessTrusted()
        if live.allowed != allowed { live.allowed = allowed }
        if live.trackpadFound != engine.isRunning { live.trackpadFound = engine.isRunning }
        let login = SMAppService.mainApp.status == .enabled
        if live.startsAtLogin != login { live.startsAtLogin = login }
    }

    // MARK: Gestures

    private func handle(_ event: GestureEvent) {
        switch event {
        case .armed, .released: break
        case let .began(edge):
            trackSwitch.gestureBegan()
            let setting = store.value[edge]
            let level = levels.level(setting.action)
            travel = Travel(setting: setting, speed: store.value.speed, level: level)
            live.activeEdge = edge
            if setting.action.isLevel { show(edge, setting.action, level, note: "Not available on this device") }
        case let .moved(edge, distance): move(edge, distance)
        case .ended: finish()
        }
    }

    private func move(_ edge: Edge, _ distance: Double) {
        guard travel != nil else { return }
        let action = store.value[edge].action
        if action.isLevel {
            let old = travel?.level ?? 0
            guard let level = travel?.moveLevel(distance), levels.set(action, to: level) else { return }
            show(edge, action, level)
            // A tick every 5 percent, and one at either end.
            if Int(old * 20) != Int(level * 20) || level == 0 || level == 1 { tick() }
        } else if let steps = travel?.steps(distance), steps != 0 {
            guard AXIsProcessTrusted() else { return show(edge, action, nil, note: "Needs Accessibility access") }
            if action == .tracks, !spotify.allowsTrackKey(soundFrom: levels.appsWithSound()) { return }
            for _ in 0..<abs(steps) { levels.step(action, forward: steps > 0) }
            let note = action == .tracks
                ? (steps > 0 ? "Next track" : "Previous track")
                : (steps > 0 ? "Next tab" : "Previous tab")
            show(edge, action, nil, forward: steps > 0, note: note)
            if action == .tracks {
                trackSwitch.switched(at: edge, forward: steps > 0, now: ProcessInfo.processInfo.systemUptime)
                if steps < 0 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + TrackSwitch.restartDelay) { [weak self] in self?.showRestarted() }
                }
            }
            tick()
        }
    }

    private func finish() {
        travel = nil
        live.activeEdge = nil
        overlay.hideSoon()
    }

    @objc private func playerReported(_ report: Notification) {
        spotify.reported(report.userInfo)
        trackSwitch.reported()
        showTrack(at: trackSwitch.target(now: ProcessInfo.processInfo.systemUptime))
    }

    private func showRestarted() {
        showTrack(at: trackSwitch.restartTarget(now: ProcessInfo.processInfo.systemUptime))
    }

    @objc private func appQuit(_ notification: Notification) {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if app?.bundleIdentifier == SpotifyState.bundleID { spotify.quit() }
    }

    private func showTrack(at target: (edge: Edge, forward: Bool)?) {
        guard let target, let track = spotify.track else { return }
        show(target.edge, .tracks, nil, forward: target.forward, track: track)
        // With the fingers still down, their lift hides the overlay.
        if travel == nil { overlay.hideSoon() }
    }

    private func show(
        _ edge: Edge, _ action: EdgeAction, _ level: Float?, forward: Bool = true, note: String = "", track: Track? = nil
    ) {
        if store.value.showLevel { overlay.show(action, at: edge, level: level, forward: forward, note: note, track: track) }
    }

    private func tick() {
        if store.value.haptics { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
    }

    // MARK: Window

    @objc private func openSettings() {
        refresh()
        if window == nil {
            let host = NSHostingController(rootView: SettingsView(store: store, live: live))
            host.sizingOptions = .preferredContentSize
            let new = NSWindow(contentViewController: host)
            new.title = "Kromka"
            new.styleMask = [.titled, .closable, .miniaturizable]
            new.isReleasedWhenClosed = false
            new.delegate = self
            new.center()
            window = new
        }
        engine.watch(true)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    /// Drops the window with its animation, so the closed app stays idle.
    public func windowWillClose(_ notification: Notification) {
        engine.watch(false)
        live.fingers = []
        DispatchQueue.main.async { self.window = nil }
    }

    public func windowDidBecomeKey(_ notification: Notification) { refresh() }

    // MARK: Menu

    public func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector, on: Bool? = nil, target: AnyObject? = nil) {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = target ?? self
            item.state = on == true ? .on : .off
        }
        add("Settings…", #selector(openSettings))
        add(hotKey == nil ? "Gestures On" : "Gestures On (⌃⌥⌘K)", #selector(togglePause), on: store.value.enabled)
        add("Start at Login", #selector(toggleLogin), on: live.startsAtLogin)
        if !live.allowed { add("Allow Access…", #selector(requestAccess)) }
        menu.addItem(.separator())
        add("Quit", #selector(NSApplication.terminate(_:)), target: NSApp)
    }

    @objc private func togglePause() { store.value.enabled.toggle() }

    /// The system prompt adds the app to the list, but macOS may not show it, so the list is opened too.
    @objc private func requestAccess() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    // MARK: Start at login

    /// Turned on at the first start of the installed copy; afterwards the user's choice stands.
    private func enableLoginItemOnce() {
        let key = "loginItemConfigured"
        guard Bundle.main.bundlePath.hasPrefix("/Applications/"), !UserDefaults.standard.bool(forKey: key) else { return }
        if (try? SMAppService.mainApp.register()) != nil { UserDefaults.standard.set(true, forKey: key) }
    }

    @objc private func toggleLogin() {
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
        refresh()
    }
}
