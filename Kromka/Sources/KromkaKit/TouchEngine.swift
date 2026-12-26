import AppKit

/// Reads fingers from the trackpads through the private MultitouchSupport framework.
public final class TouchEngine: @unchecked Sendable {
    /// The framework's callback has no context argument.
    fileprivate static weak var current: TouchEngine?

    private struct Pad {
        let device: CFTypeRef
        let width: Double
        let height: Double
        var recognizer: GestureRecognizer
        var touched = false
    }

    private let lock = NSLock()
    private var pads: [UnsafeRawPointer: Pad] = [:]
    private var edges: Set<Edge> = []
    private var strip = 10.0
    private var watching = false
    private let api = MultitouchAPI()
    let blocker = ScrollBlocker()

    var onEvent: @MainActor (GestureEvent) -> Void = { _ in }
    /// Finger positions in 0...1, delivered only while `watch` is on.
    var onContacts: @MainActor ([CGPoint]) -> Void = { _ in }

    public init() { Self.current = self }

    public var isRunning: Bool { lock.withLock { !pads.isEmpty } }

    func configure(edges: Set<Edge>, strip: Double) {
        lock.withLock { (self.edges, self.strip) = (edges, strip) }
    }

    func watch(_ on: Bool) { lock.withLock { watching = on } }

    /// Trackpads only: a Magic Mouse is much narrower.
    private func trackpads() -> [(device: CFTypeRef, width: Double, height: Double)] {
        guard let api, let list = api.createList()?.takeRetainedValue() as? [CFTypeRef] else { return [] }
        return list.compactMap { device in
            var width: Int32 = 0
            var height: Int32 = 0
            _ = api.surface(Self.pointer(device), &width, &height)
            return width > 9000 && height > 6000 ? (device, Double(width) / 100, Double(height) / 100) : nil
        }
    }

    public func start() {
        stop()
        guard let api else { return }
        for (device, width, height) in trackpads() {
            let key = Self.pointer(device)
            lock.withLock {
                pads[key] = Pad(
                    device: device, width: width, height: height, recognizer: GestureRecognizer(width: width, height: height))
            }
            api.register(key, contactCallback)
            _ = api.start(key, 0)
        }
    }

    public func stop() {
        let old = lock.withLock { () -> [UnsafeRawPointer] in
            defer { pads = [:] }
            retired += pads.values.map(\.device)
            return Array(pads.keys)
        }
        for key in old {
            api?.unregister(key, contactCallback)
            _ = api?.stop(key)
        }
        blocker.set(.off)
    }

    /// Stopped devices stay referenced: a late callback may still arrive on the framework's thread.
    private var retired: [CFTypeRef] = []

    func restartIfTrackpadsChanged() {
        if trackpads().count != lock.withLock({ pads.count }) { start() }
    }

    private static func pointer(_ device: CFTypeRef) -> UnsafeRawPointer {
        UnsafeRawPointer(Unmanaged.passUnretained(device as AnyObject).toOpaque())
    }

    /// Runs on the framework's thread, for every frame while something touches the trackpad.
    fileprivate func frame(_ key: UnsafeRawPointer, _ touches: UnsafeRawPointer?, _ count: Int) {
        lock.lock()
        guard var pad = pads[key] else { return lock.unlock() }
        let contacts = touches.map { MultitouchAPI.contacts($0, count, width: pad.width, height: pad.height) } ?? []
        // Palms often rest on the trackpad while typing.
        let typing = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown) < 0.4
        let events = pad.recognizer.update(contacts, edges: edges, strip: strip, typing: typing)
        let newTouch = !pad.touched && !contacts.isEmpty
        pad.touched = !contacts.isEmpty
        pads[key] = pad
        let points = watching ? contacts.map { CGPoint(x: $0.x / pad.width, y: $0.y / pad.height) } : nil
        lock.unlock()

        // The coasting after a gesture is swallowed until the next touch.
        if newTouch { blocker.set(.off) }
        for event in events {
            switch event {
            case .armed: blocker.set(.gesture)
            case .released: blocker.set(.off)
            case .ended: blocker.set(.momentum)
            case .began, .moved: break
            }
        }
        guard !events.isEmpty || points != nil else { return }
        DispatchQueue.main.async { [self] in
            MainActor.assumeIsolated {
                events.forEach(onEvent)
                if let points { onContacts(points) }
            }
        }
    }
}

private let contactCallback: MultitouchAPI.Callback = { device, touches, count, _, _ in
    if let device { TouchEngine.current?.frame(UnsafeRawPointer(device), touches.map { UnsafeRawPointer($0) }, Int(count)) }
    return 0
}

/// The few functions used from MultitouchSupport, resolved at run time.
private struct MultitouchAPI {
    typealias Callback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
    typealias CreateList = @convention(c) () -> Unmanaged<CFArray>?
    typealias Register = @convention(c) (UnsafeRawPointer, Callback) -> Void
    typealias Start = @convention(c) (UnsafeRawPointer, Int32) -> Int32
    typealias Stop = @convention(c) (UnsafeRawPointer) -> Int32
    typealias Surface = @convention(c) (UnsafeRawPointer, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32

    let createList: CreateList
    let register: Register
    let unregister: Register
    let start: Start
    let stop: Stop
    let surface: Surface

    init?() {
        let library = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)
        guard let list = dlsym(library, "MTDeviceCreateList"),
              let register = dlsym(library, "MTRegisterContactFrameCallback"),
              let unregister = dlsym(library, "MTUnregisterContactFrameCallback"),
              let start = dlsym(library, "MTDeviceStart"), let stop = dlsym(library, "MTDeviceStop"),
              let surface = dlsym(library, "MTDeviceGetSensorSurfaceDimensions") else { return nil }
        createList = unsafeBitCast(list, to: CreateList.self)
        self.register = unsafeBitCast(register, to: Register.self)
        self.unregister = unsafeBitCast(unregister, to: Register.self)
        self.start = unsafeBitCast(start, to: Start.self)
        self.stop = unsafeBitCast(stop, to: Stop.self)
        self.surface = unsafeBitCast(surface, to: Surface.self)
    }

    /// Layout of one touch record, checked on macOS 26: 96 bytes with the identifier at 16,
    /// the state at 20, the normalized position at 32 and the major axis in mm at 60.
    static func contacts(_ base: UnsafeRawPointer, _ count: Int, width: Double, height: Double) -> [Contact] {
        (0..<count).compactMap { index in
            let touch = base + index * 96
            let state = touch.load(fromByteOffset: 20, as: Int32.self)
            let x = touch.load(fromByteOffset: 32, as: Float.self)
            let y = touch.load(fromByteOffset: 36, as: Float.self)
            // 3 is touching down, 4 is touching. Others are hovering or lifting.
            guard state == 3 || state == 4, (-0.1...1.1).contains(x), (-0.1...1.1).contains(y) else { return nil }
            return Contact(
                id: touch.load(fromByteOffset: 16, as: Int32.self), x: Double(x) * width, y: Double(y) * height,
                major: Double(touch.load(fromByteOffset: 60, as: Float.self)))
        }
    }
}
