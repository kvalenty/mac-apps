import Foundation

public enum EdgeAction: String, Codable, CaseIterable, Identifiable {
    case volume, brightness, keyboard, microphone, tracks, tabs, none
    public var id: String { rawValue }

    /// Follows the finger, as opposed to acting in steps.
    var isLevel: Bool { [.volume, .brightness, .keyboard, .microphone].contains(self) }
}

public struct EdgeSetting: Codable, Equatable {
    public var action: EdgeAction
    public var inverted: Bool

    public init(action: EdgeAction, inverted: Bool = false) {
        self.action = action
        self.inverted = inverted
    }
}

public struct Preferences: Codable, Equatable {
    public var enabled = true
    public var left = EdgeSetting(action: .brightness)
    public var right = EdgeSetting(action: .volume)
    public var top = EdgeSetting(action: .tracks)
    public var bottom = EdgeSetting(action: .keyboard)
    /// Width of the edge zone in millimeters.
    public var strip = 10.0
    /// 1 means 80 mm of travel for the whole range.
    public var speed = 1.0
    public var haptics = true
    public var showLevel = true

    public init() {}

    public subscript(edge: Edge) -> EdgeSetting {
        get {
            switch edge {
            case .left: return left
            case .right: return right
            case .top: return top
            case .bottom: return bottom
            }
        }
        set {
            switch edge {
            case .left: left = newValue
            case .right: right = newValue
            case .top: top = newValue
            case .bottom: bottom = newValue
            }
        }
    }

    /// Other edges that already have this action.
    public func edges(with action: EdgeAction, except edge: Edge) -> [Edge] {
        action == .none ? [] : Edge.allCases.filter { $0 != edge && self[$0].action == action }
    }

    public var activeEdges: Set<Edge> {
        enabled ? Set(Edge.allCases.filter { self[$0].action != .none }) : []
    }
}

@MainActor
public final class PreferencesStore: ObservableObject {
    @Published public var value: Preferences {
        didSet {
            guard value != oldValue else { return }
            if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
            onChange(value)
        }
    }
    var onChange: (Preferences) -> Void = { _ in }
    private let defaults: UserDefaults
    private let key = "preferences"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        value = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) } ?? Preferences()
    }
}
