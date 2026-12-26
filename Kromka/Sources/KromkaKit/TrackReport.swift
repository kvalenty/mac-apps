import Foundation

/// The track in a report that Spotify sends to every app on the Mac when its playback changes.
public struct Track: Equatable {
    public static let reportName = Notification.Name("com.spotify.client.PlaybackStateChanged")
    /// How long the overlay keeps the title after it arrives.
    static let shownFor = 2.0

    public let title: String
    /// Empty when the report has none.
    public let artist: String

    /// nil unless the report says that a track with a title is playing.
    public init?(report: [AnyHashable: Any]?) {
        guard let report, report["Player State"] as? String == "Playing" else { return nil }
        title = Self.line(report["Name"])
        artist = Self.line(report["Artist"])
        if title.isEmpty { return nil }
    }

    /// One line of text. Any local app can send a report, so its length is limited, in Unicode scalars:
    /// a single character can hold any number of combining marks.
    private static func line(_ value: Any?) -> String {
        String((value as? String ?? "").unicodeScalars.prefix(200)).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Seconds from the lift of the fingers, or from a later report, until the overlay hides.
    public static func hideDelay(titleShownAt shown: TimeInterval?, now: TimeInterval) -> TimeInterval {
        guard let shown else { return 0.8 }
        return max(shown + shownFor - now, 0)
    }
}

/// Remembers the last track switch, because only a report that follows it soon may open the overlay.
public struct TrackSwitch {
    static let reportWindow = 2.0

    private var last: (edge: Edge, forward: Bool, time: TimeInterval)?

    public init() {}

    public mutating func gestureBegan() { last = nil }

    /// The left and right edges have no room for a title.
    public mutating func switched(at edge: Edge, forward: Bool, now: TimeInterval) {
        last = edge.isVertical ? nil : (edge, forward, now)
    }

    /// Where to show a report that arrives now; nil when it does not belong to a switch.
    public func target(now: TimeInterval) -> (edge: Edge, forward: Bool)? {
        guard let last, now - last.time <= Self.reportWindow else { return nil }
        return (last.edge, last.forward)
    }
}
