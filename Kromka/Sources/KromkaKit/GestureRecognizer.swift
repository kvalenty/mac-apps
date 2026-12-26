import Foundation

public enum Edge: String, Codable, CaseIterable, Identifiable {
    case left, right, top, bottom
    public var id: String { rawValue }
    var isVertical: Bool { self == .left || self == .right }
}

/// One finger, in millimeters from the bottom left corner of the trackpad.
public struct Contact: Equatable {
    public var id: Int32
    public var x: Double
    public var y: Double
    /// Length of the contact area. Fingers are around 9 mm, palms are larger.
    public var major: Double

    public init(id: Int32, x: Double, y: Double, major: Double = 9) {
        (self.id, self.x, self.y, self.major) = (id, x, y, major)
    }
}

public enum GestureEvent: Equatable {
    /// Two fingers rest at an edge; scrolling should wait.
    case armed
    /// It was not our gesture after all.
    case released
    case began(Edge)
    /// Millimeters along the edge; up and right are positive.
    case moved(Edge, Double)
    case ended(Edge)
}

/// Recognizes two fingers sliding along a trackpad edge.
///
/// The gesture must start at the edge. After that it follows the fingers until one lifts,
/// even if they drift inwards.
public struct GestureRecognizer {
    static let palmMajor = 15.0
    static let maxFingerDistance = 60.0
    static let maxTravelBeforeSecondFinger = 5.0
    static let startDistance = 3.0

    private enum State {
        case idle, rejected
        case armed(Set<Edge>, [Contact])
        case active(Edge, last: Double)
    }

    private let width: Double
    private let height: Double
    private var state = State.idle
    private var origins: [Int32: Contact] = [:]

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }

    /// `edges` are the ones with an action, `strip` is the width of the edge zone in millimeters.
    public mutating func update(_ contacts: [Contact], edges: Set<Edge>, strip: Double, typing: Bool = false) -> [GestureEvent] {
        origins = Dictionary(contacts.map { ($0.id, origins[$0.id] ?? $0) }, uniquingKeysWith: { first, _ in first })

        guard contacts.count == 2, contacts[0].id != contacts[1].id, !contacts.contains(where: { $0.major > Self.palmMajor }) else {
            let events = cancel()
            state = contacts.count < 2 ? .idle : .rejected
            return events
        }

        switch state {
        case .rejected:
            return []
        case .idle:
            let candidates = edges.filter { isAt($0, contacts, strip: strip) }
            let apart = hypot(contacts[0].x - contacts[1].x, contacts[0].y - contacts[1].y)
            let resting = contacts.allSatisfy {
                hypot($0.x - origins[$0.id]!.x, $0.y - origins[$0.id]!.y) <= Self.maxTravelBeforeSecondFinger
            }
            guard !candidates.isEmpty, !typing, resting, apart <= Self.maxFingerDistance else {
                state = .rejected
                return []
            }
            state = .armed(candidates, contacts)
            return [.armed]
        case let .armed(candidates, start):
            return tryToBegin(contacts, candidates: candidates, start: start, strip: strip)
        case let .active(edge, last):
            let position = Self.position(contacts, vertical: edge.isVertical)
            state = .active(edge, last: position)
            return position == last ? [] : [.moved(edge, position - last)]
        }
    }

    private mutating func cancel() -> [GestureEvent] {
        switch state {
        case .armed: return [.released]
        case let .active(edge, _): return [.ended(edge)]
        default: return []
        }
    }

    private mutating func tryToBegin(
        _ contacts: [Contact], candidates: Set<Edge>, start: [Contact], strip: Double
    ) -> [GestureEvent] {
        let dx = Self.position(contacts, vertical: false) - Self.position(start, vertical: false)
        let dy = Self.position(contacts, vertical: true) - Self.position(start, vertical: true)
        let distance = max(abs(dx), abs(dy))
        // Fingers moving apart barely shift their center, so a pinch is caught separately.
        let steps = contacts.map { now -> Double in
            guard let from = start.first(where: { $0.id == now.id }) else { return 0 }
            return abs(dy) > abs(dx) ? now.y - from.y : now.x - from.x
        }
        let opposite = steps[0] * steps[1] < 0 && min(abs(steps[0]), abs(steps[1])) > 1.5
        if !opposite, distance < Self.startDistance { return [] }

        let vertical = abs(dy) > abs(dx)
        let straight = distance > 1.5 * min(abs(dx), abs(dy))
        guard !opposite, straight,
              let edge = candidates.filter({ $0.isVertical == vertical })
                .min(by: { nearest($0, contacts) < nearest($1, contacts) })
        else {
            state = .rejected
            return [.released]
        }
        state = .active(edge, last: Self.position(contacts, vertical: vertical))
        return [.began(edge)]
    }

    private static func position(_ contacts: [Contact], vertical: Bool) -> Double {
        contacts.reduce(0) { $0 + (vertical ? $1.y : $1.x) } / Double(contacts.count)
    }

    private func distance(_ edge: Edge, _ contact: Contact) -> Double {
        switch edge {
        case .left: return contact.x
        case .right: return width - contact.x
        case .top: return height - contact.y
        case .bottom: return contact.y
        }
    }

    private func nearest(_ edge: Edge, _ contacts: [Contact]) -> Double {
        contacts.map { distance(edge, $0) }.min() ?? .infinity
    }

    /// One finger must be inside the strip. The other may be next to it, further from the edge.
    private func isAt(_ edge: Edge, _ contacts: [Contact], strip: Double) -> Bool {
        let far = contacts.map { distance(edge, $0) }.max() ?? .infinity
        return nearest(edge, contacts) <= strip && far <= strip + (edge.isVertical ? 22 : 8)
    }
}
