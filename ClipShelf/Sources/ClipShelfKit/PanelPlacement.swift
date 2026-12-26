import Foundation

public enum PanelStyle {
    /// Grows out of the display notch.
    case notch
    /// Hangs below the menu bar.
    case dropdown
}

/// Pure geometry, in screen coordinates with the origin at the bottom left.
public enum PanelPlacement {
    public static let width: CGFloat = 760
    /// Height without the part hidden behind the notch.
    public static let contentHeight: CGFloat = 262

    public static func belowNotch(_ notch: CGRect) -> CGRect {
        let height = contentHeight + notch.height
        return CGRect(x: notch.midX - width / 2, y: notch.maxY - height, width: width, height: height)
    }

    /// Centered on `centerX`, but always inside the visible area.
    public static func dropdown(centerX: CGFloat, visible: CGRect) -> CGRect {
        let x = max(visible.minX + 8, min(centerX - width / 2, visible.maxX - width - 8))
        return CGRect(x: x, y: visible.maxY - contentHeight - 6, width: width, height: contentHeight)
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
