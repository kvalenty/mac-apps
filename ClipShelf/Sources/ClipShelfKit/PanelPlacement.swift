import Foundation

/// Pure geometry, in screen coordinates with the origin at the bottom left.
public enum PanelPlacement {
    public static let size = CGSize(width: 720, height: 440)
    public static let gap: CGFloat = 8

    /// Hangs below the menu bar and the notch, centered on `centerX` but always inside the visible area.
    public static func frame(centerX: CGFloat, visible: CGRect, notch: CGRect?) -> CGRect {
        // Without a visible menu bar the visible area reaches the top of the screen, notch included.
        let top = min(visible.maxY, notch?.minY ?? visible.maxY)
        let x = max(visible.minX + gap, min(centerX - size.width / 2, visible.maxX - size.width - gap))
        return CGRect(x: x, y: top - gap - size.height, width: size.width, height: size.height)
    }

    /// One point larger, because the pointer rests exactly on the screen edge.
    public static func isOnTrigger(_ pointer: CGPoint, _ trigger: CGRect) -> Bool {
        trigger.insetBy(dx: -1, dy: -1).contains(pointer)
    }

    /// Reaches past the gap, so the way from the trigger does not close the panel.
    public static func isOnPanel(_ pointer: CGPoint, _ panel: CGRect) -> Bool {
        panel.insetBy(dx: -gap - 4, dy: -gap - 4).contains(pointer)
    }
}

/// Decides when resting the pointer opens the panel and when leaving closes it.
public struct HoverTracker {
    public enum Action { case none, open, close }
    static let openDelay = 0.2
    static let closeDelay = 0.35
    private var since: TimeInterval?
    /// False until the pointer leaves the trigger, so a dismissed panel does not pop back.
    private var armed = true

    public init() {}

    public mutating func disarm() {
        armed = false
        since = nil
    }

    public mutating func update(onTrigger: Bool, onPanel: Bool, isOpen: Bool, now: TimeInterval) -> Action {
        if !onTrigger { armed = true }
        let waiting = isOpen ? !onTrigger && !onPanel : onTrigger && armed
        guard waiting else {
            since = nil
            return .none
        }
        let start = since ?? now
        since = start
        guard now - start >= (isOpen ? Self.closeDelay : Self.openDelay) else { return .none }
        since = nil
        return isOpen ? .close : .open
    }
}
