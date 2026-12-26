// Self-checks. They change nothing: hardware levels are only written back with their current value.
import AppKit
import KromkaKit
import SwiftUI

// SwiftUI has an Edge too.
typealias Edge = KromkaKit.Edge

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "ok   " : "FAIL ", name)
    if !ok { failures += 1 }
}

/// Plays two fingers moving from one place to another and returns the events, moves summed up.
func play(
    from a: (Double, Double), _ b: (Double, Double), by d: (Double, Double), d2: (Double, Double)? = nil,
    edges: Set<Edge> = Set(Edge.allCases), typing: Bool = false, major: Double = 9
) -> (began: Edge?, distance: Double, events: [GestureEvent]) {
    var recognizer = GestureRecognizer(width: 142, height: 85)
    var events: [GestureEvent] = []
    let second = d2 ?? d
    for step in 0...20 {
        let t = Double(step) / 20
        events += recognizer.update([
            Contact(id: 1, x: a.0 + d.0 * t, y: a.1 + d.1 * t, major: major),
            Contact(id: 2, x: b.0 + second.0 * t, y: b.1 + second.1 * t),
        ], edges: edges, strip: 10, typing: typing)
    }
    events += recognizer.update([], edges: edges, strip: 10)
    var began: Edge?
    var distance = 0.0
    for event in events {
        if case let .began(edge) = event { began = edge }
        if case let .moved(_, step) = event { distance += step }
    }
    return (began, distance, events)
}

func checkGestures() {
    let right = play(from: (137, 20), (120, 22), by: (0, 40))
    check("right edge, up", right.began == .right && right.distance > 34 && right.distance <= 40)
    check("gesture is announced and ended", right.events.first == .armed && right.events.last == .ended(.right))
    check("right edge, down", play(from: (137, 70), (120, 72), by: (0, -40)).distance < -34)
    check("left edge", play(from: (4, 20), (22, 22), by: (0, 30)).began == .left)
    check("fingers one above the other", play(from: (137, 20), (136, 40), by: (0, 30)).began == .right)
    check("top edge", play(from: (40, 80), (60, 78), by: (40, 0)).began == .top)
    check("bottom edge", play(from: (90, 5), (70, 7), by: (-40, 0)).began == .bottom)
    check("scrolling in the middle is left alone", play(from: (60, 30), (80, 32), by: (0, 30)).events.isEmpty)
    check("scrolling near the edge is left alone", play(from: (122, 30), (105, 32), by: (0, 30)).events.isEmpty)
    check("swipe from the edge inwards is given back", play(from: (138, 40), (125, 42), by: (-40, 0)).events == [.armed, .released])
    check("diagonal is given back", play(from: (137, 20), (120, 22), by: (-25, 25)).events == [.armed, .released])
    check("pinch is given back", play(from: (137, 40), (125, 42), by: (0, 15), d2: (0, -15)).events == [.armed, .released])
    let corner: ((Double, Double), (Double, Double)) = ((137, 80), (120, 79))
    check("corner, moving down", play(from: corner.0, corner.1, by: (0, -30)).began == .right)
    check("corner, moving left", play(from: corner.0, corner.1, by: (-30, 0)).began == .top)
    check("edge without an action", play(from: (137, 20), (120, 22), by: (0, 40), edges: [.left]).events.isEmpty)
    check("ignored while typing", play(from: (137, 20), (120, 22), by: (0, 40), typing: true).events.isEmpty)
    check("palm is ignored", play(from: (137, 20), (120, 22), by: (0, 40), major: 20).events.isEmpty)

    var recognizer = GestureRecognizer(width: 142, height: 85)
    let edges = Set(Edge.allCases)
    let two = [Contact(id: 1, x: 137, y: 20), Contact(id: 2, x: 120, y: 20)]
    _ = recognizer.update(two, edges: edges, strip: 10)
    check("third finger cancels", recognizer.update(two + [Contact(id: 3, x: 100, y: 20)], edges: edges, strip: 10) == [.released])
    check("and it stays cancelled until fingers lift", recognizer.update(two, edges: edges, strip: 10).isEmpty)

    recognizer = GestureRecognizer(width: 142, height: 85)
    _ = recognizer.update([Contact(id: 1, x: 80, y: 20)], edges: edges, strip: 10)
    _ = recognizer.update([Contact(id: 1, x: 137, y: 20)], edges: edges, strip: 10)
    check("pointer moved to the edge is not a gesture", recognizer.update(two, edges: edges, strip: 10).isEmpty)
}

func checkTravel() {
    var volume = Travel(setting: EdgeSetting(action: .volume), speed: 1, level: 0.5)
    check("40 mm is half the range", abs((volume.moveLevel(20) ?? 0) - 0.75) < 0.001)
    _ = volume.moveLevel(200)
    check("level stops at the end and turns back at once", volume.level == 1 && (volume.moveLevel(-8) ?? 1) < 0.95)
    var inverted = Travel(setting: EdgeSetting(action: .volume, inverted: true), speed: 2, level: 0.5)
    check("inverted and faster", abs((inverted.moveLevel(10) ?? 0) - 0.25) < 0.001)
    var tracks = Travel(setting: EdgeSetting(action: .tracks), speed: 1, level: nil)
    check("one track per gesture", (0..<10).map { _ in tracks.steps(-10) }.reduce(0, +) == -1)
    var tabs = Travel(setting: EdgeSetting(action: .tabs), speed: 1, level: nil)
    check("tabs follow the fingers", (0..<10).map { _ in tabs.steps(4.5) }.reduce(0, +) == 3)
}

@MainActor func checkApp() {
    let name = "kromka-checks-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let store = PreferencesStore(defaults: defaults)
    store.value[.top].action = .tabs
    store.value.strip = 14
    check("settings survive restart", PreferencesStore(defaults: defaults).value == store.value)
    check("steps show their direction", [EdgeAction.tracks, .tabs].allSatisfy { $0.symbol(forward: true) != $0.symbol(forward: false) })
    check("used actions are marked", Preferences().edges(with: .volume, except: .left) == [.right]
        && Preferences().edges(with: .volume, except: .right).isEmpty)

    // Version 0.2 also stored a player choice.
    var json = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(store.value)) as! [String: Any]
    json["trackPlayer"] = "current"
    defaults.set(try! JSONSerialization.data(withJSONObject: json), forKey: "preferences")
    check("settings of version 0.2 still load", PreferencesStore(defaults: defaults).value == store.value)
    store.value.enabled = false
    check("pause turns every edge off", store.value.activeEdges.isEmpty)

    let levels = SystemLevels()
    for action in [EdgeAction.volume, .microphone, .brightness, .keyboard] {
        guard let level = levels.level(action) else { print("      \(action): not available"); continue }
        let wrote = levels.set(action, to: level)
        let after = levels.level(action) ?? -1
        check("\(action) can be read and written (\(Int(level * 100))%)", wrote && abs(after - level) < 0.03)
    }
    let engine = TouchEngine()
    engine.start()
    check("trackpad is found", engine.isRunning)
    engine.stop()
    print("      accessibility for this process:", AXIsProcessTrusted())
}

@MainActor func checkOverlay() {
    func size(_ edge: Edge, _ action: EdgeAction, level: Float? = nil, note: String = "") -> CGSize {
        let model = LevelModel()
        model.edge = edge
        model.action = action
        model.level = level
        model.note = note
        return NSHostingView(rootView: LevelView(model: model).card).fittingSize
    }
    let steps = [(EdgeAction.tracks, "Next track"), (.tracks, "Previous track"), (.tabs, "Next tab"), (.tabs, "Previous tab")]
        .map { size(.top, $0.0, note: $0.1).width }
    check("steps have one compact width \(steps)", Set(steps).count == 1 && (160...170).contains(steps[0]))
    let messages = ["Needs Accessibility access", "Not available on this device"].map { size(.bottom, .tracks, note: $0).width }
    check("messages fit the overlay window \(messages)", messages.allSatisfy { $0 > steps[0] && $0 <= 290 })
    check("overlay with a bar keeps its size", size(.top, .volume, level: 0.5) == CGSize(width: 290, height: 52)
        && size(.right, .volume, level: 0.5) == CGSize(width: 58, height: 230))
}

@MainActor func save<V: View>(_ view: V, _ file: URL) throws {
    let host = NSHostingView(rootView: view)
    host.frame = NSRect(origin: .zero, size: host.fittingSize)
    let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.contentView = host
    RunLoop.main.run(until: Date().addingTimeInterval(0.4))
    let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
    host.cacheDisplay(in: host.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(to: file)
}

@MainActor func snapshots(_ folder: URL) throws {
    let store = PreferencesStore(defaults: UserDefaults(suiteName: "kromka-pictures")!)
    store.value = Preferences()
    let live = LiveState()
    live.startsAtLogin = true
    let back = Color(nsColor: .windowBackgroundColor)
    try save(SettingsView(store: store, live: live, selected: .right, frozenAt: 1.05).background(back), folder.appendingPathComponent("right.png"))
    live.allowed = false
    store.value[.left].action = .volume
    try save(SettingsView(store: store, live: live, selected: .top, frozenAt: 1.2).background(back), folder.appendingPathComponent("top.png"))
    let model = LevelModel()
    model.level = 0.62
    model.visible = true
    let second = LevelModel()
    second.edge = .bottom
    second.action = .keyboard
    second.level = 0.4
    second.visible = true
    let third = LevelModel()
    third.edge = .top
    third.action = .tracks
    third.forward = false
    third.note = "Previous track"
    third.visible = true
    try save(HStack(spacing: 24) { LevelView(model: model); VStack(spacing: 24) { LevelView(model: second); LevelView(model: third) } }
        .padding(24).background(back), folder.appendingPathComponent("levels.png"))
}

checkGestures()
checkTravel()
MainActor.assumeIsolated {
    checkApp()
    checkOverlay()
    if CommandLine.arguments.count > 1 {
        do { try snapshots(URL(fileURLWithPath: CommandLine.arguments[1])) } catch { check("pictures: \(error)", false) }
    }
}
print(failures == 0 ? "All checks passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
