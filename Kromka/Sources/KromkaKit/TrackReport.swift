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

/// What Spotify does, as far as its reports tell.
public struct SpotifyState {
    public static let bundleID = "com.spotify.client"

    /// nil before the first report, and when a report does not name the state.
    private var playing: Bool?
    /// The song of the last report, kept only while it plays.
    public private(set) var track: Track?

    public init() {}

    public mutating func reported(_ report: [AnyHashable: Any]?) {
        playing = (report?["Player State"] as? String).map { $0 == "Playing" }
        track = Track(report: report)
    }

    public mutating func quit() { self = SpotifyState() }

    /// Whether a track key would reach something that plays; otherwise it could start paused music.
    /// `apps` are the bundle identifiers of the apps that output sound, nil when macOS does not tell.
    public func allowsTrackKey(soundFrom apps: [String]?) -> Bool {
        guard playing != true, let apps else { return true }
        // Spotify's output stays open for about 2 seconds after a pause, so its own report counts more.
        return apps.contains { playing == nil || !$0.hasPrefix("com.spotify.") }
    }
}

/// Remembers the last track switch, because only a report that follows it soon may open the overlay.
public struct TrackSwitch {
    static let reportWindow = 2.0
    /// "Previous" in the middle of a song only restarts it, and Spotify sends no report then.
    public static let restartDelay = 0.3

    private var last: (edge: Edge, forward: Bool, time: TimeInterval, reported: Bool)?

    public init() {}

    public mutating func gestureBegan() { last = nil }

    /// The left and right edges have no room for a title.
    public mutating func switched(at edge: Edge, forward: Bool, now: TimeInterval) {
        last = edge.isVertical ? nil : (edge, forward, now, false)
    }

    public mutating func reported() { last?.reported = true }

    /// Where to show a report that arrives now; nil when it does not belong to a switch.
    public func target(now: TimeInterval) -> (edge: Edge, forward: Bool)? {
        guard let last, now - last.time <= Self.reportWindow else { return nil }
        return (last.edge, last.forward)
    }

    /// Where to show the remembered song; nil unless "previous" has stayed without a report for long enough.
    public func restartTarget(now: TimeInterval) -> (edge: Edge, forward: Bool)? {
        guard let last, !last.forward, !last.reported, now - last.time >= Self.restartDelay else { return nil }
        return target(now: now)
    }
}
