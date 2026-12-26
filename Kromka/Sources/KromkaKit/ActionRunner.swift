import Foundation

/// Turns millimeters of finger travel into level changes and steps.
public struct Travel {
    /// Travel for the whole range at normal speed.
    static let fullRange = 80.0
    static let tabStep = 14.0
    static let trackStep = 18.0

    private let action: EdgeAction
    private let factor: Double
    public private(set) var level: Double?
    private var rest = 0.0
    private var done = false

    public init(setting: EdgeSetting, speed: Double, level: Float?) {
        action = setting.action
        factor = (setting.inverted ? -1 : 1) * speed
        self.level = level.map(Double.init)
    }

    /// New level, or nil when it did not change.
    public mutating func moveLevel(_ millimeters: Double) -> Float? {
        guard let old = level else { return nil }
        let new = min(max(old + millimeters * factor / Self.fullRange, 0), 1)
        level = new
        return new == old ? nil : Float(new)
    }

    /// Number of steps to take now. Tracks change once per gesture, tabs as far as the fingers go.
    public mutating func steps(_ millimeters: Double) -> Int {
        guard !done else { return 0 }
        rest += millimeters * factor
        let step = action == .tracks ? Self.trackStep : Self.tabStep
        let count = Int(rest / step)
        rest -= Double(count) * step
        guard action == .tracks, count != 0 else { return count }
        done = true
        return count.signum()
    }
}
