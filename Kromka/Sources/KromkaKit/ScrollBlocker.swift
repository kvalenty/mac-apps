@preconcurrency import CoreFoundation
import AppKit

/// Swallows trackpad scrolling while a gesture runs, so the page under the pointer stays put.
///
/// The event tap lives on its own thread and is switched on only around a gesture:
/// ordinary scrolling never passes through this app. Needs the Accessibility permission.
final class ScrollBlocker: @unchecked Sendable {
    enum Mode { case off, gesture, momentum }

    private let lock = NSLock()
    private var mode = Mode.off
    private var tap: CFMachPort?

    /// Safe to call repeatedly; does nothing until the permission is there.
    @MainActor func startIfAllowed() {
        guard tap == nil, AXIsProcessTrusted() else { return }
        let callback: CGEventTapCallBack = { _, type, event, context in
            Unmanaged<ScrollBlocker>.fromOpaque(context!).takeUnretainedValue().handle(type, event)
        }
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: 1 << CGEventMask(CGEventType.scrollWheel.rawValue), callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        lock.withLock { tap = port }
        let thread = Thread {
            CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
            CFRunLoopRun()
        }
        thread.name = "Kromka scroll tap"
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    func set(_ new: Mode) {
        lock.lock()
        defer { lock.unlock() }
        guard new != mode else { return }
        mode = new
        if let tap { CGEvent.tapEnable(tap: tap, enable: new != .off) }
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        lock.lock()
        defer { lock.unlock() }
        if type == .tapDisabledByTimeout {
            if mode != .off, let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        // A mouse wheel has no phases and always passes.
        let touching = event.getIntegerValueField(.scrollWheelEventScrollPhase) != 0
        let coasting = event.getIntegerValueField(.scrollWheelEventMomentumPhase) != 0
        return mode != .off && (touching || coasting) ? nil : Unmanaged.passUnretained(event)
    }
}
