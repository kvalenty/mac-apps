import AppKit
import Carbon.HIToolbox
import CoreAudio

/// Reads and changes system levels, all in 0...1. A nil level means the hardware does not offer it.
///
/// Display and keyboard brightness have no public API, so they are looked up at run time
/// and simply become unavailable if Apple removes them.
@MainActor
public final class SystemLevels {
    public init() {}

    public func level(_ action: EdgeAction) -> Float? {
        switch action {
        case .volume: return audioLevel(input: false)
        case .microphone: return audioLevel(input: true)
        case .brightness: return displayBrightness()
        case .keyboard: return keyboard.flatMap { $0.get($0.client, Self.getSelector, $0.id) }
        case .tracks, .tabs, .none: return nil
        }
    }

    @discardableResult
    public func set(_ action: EdgeAction, to level: Float) -> Bool {
        let level = min(max(level, 0), 1)
        switch action {
        case .volume: return setAudio(level, input: false)
        case .microphone: return setAudio(level, input: true)
        case .brightness: return setDisplay?(Self.builtInDisplay, level) == 0
        case .keyboard: return keyboard.map { $0.set($0.client, Self.setSelector, level, $0.id) } ?? false
        case .tracks, .tabs, .none: return false
        }
    }

    /// One step of a stepwise action. Needs the Accessibility permission.
    func step(_ action: EdgeAction, forward: Bool) {
        switch action {
        case .tracks: mediaKey(forward ? 17 : 18)
        case .tabs: controlTab(shift: !forward)
        default: break
        }
    }

    // MARK: Audio

    private func audioDevice(input: Bool) -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(
            mSelector: input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        return status == noErr && device != kAudioObjectUnknown ? device : nil
    }

    private func volumeAddress(input: Bool) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: 0x766D_7663, // 'vmvc', the virtual main volume
            mScope: input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
    }

    private func audioLevel(input: Bool) -> Float? {
        guard let device = audioDevice(input: input) else { return nil }
        var address = volumeAddress(input: input)
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    private func setAudio(_ level: Float, input: Bool) -> Bool {
        guard let device = audioDevice(input: input) else { return false }
        var address = volumeAddress(input: input)
        var value = level
        guard AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &value) == noErr
        else { return false }
        address.mSelector = kAudioDevicePropertyMute
        if level > 0, AudioObjectHasProperty(device, &address) {
            var mute: UInt32 = 0
            AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &mute)
        }
        return true
    }

    /// Bundle identifiers of the apps that output sound now, "" for one without; nil when macOS does not tell.
    public func appsWithSound() -> [String]? {
        func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
            AudioObjectPropertyAddress(
                mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        }
        let system = AudioObjectID(kAudioObjectSystemObject)
        let stride = MemoryLayout<AudioObjectID>.stride
        var list = address(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &list, 0, nil, &size) == noErr else { return nil }
        var processes = [AudioObjectID](repeating: 0, count: Int(size) / stride)
        // System services are always in the list, so an empty one means that it is closed to Kromka.
        guard !processes.isEmpty, AudioObjectGetPropertyData(system, &list, 0, nil, &size, &processes) == noErr, size > 0
        else { return nil }
        return processes.prefix(Int(size) / stride).compactMap { process in
            var running: UInt32 = 0
            var runningSize = UInt32(MemoryLayout<UInt32>.size)
            var output = address(kAudioProcessPropertyIsRunningOutput)
            guard AudioObjectGetPropertyData(process, &output, 0, nil, &runningSize, &running) == noErr, running != 0
            else { return nil }
            var name: Unmanaged<CFString>?
            var nameSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
            var bundleID = address(kAudioProcessPropertyBundleID)
            guard AudioObjectGetPropertyData(process, &bundleID, 0, nil, &nameSize, &name) == noErr else { return "" }
            return name?.takeRetainedValue() as String? ?? ""
        }
    }

    // MARK: Display

    private typealias GetDisplay = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetDisplay = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private static let displayServices = dlopen(
        "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    private let getDisplay = dlsym(displayServices, "DisplayServicesGetBrightness").map { unsafeBitCast($0, to: GetDisplay.self) }
    private let setDisplay = dlsym(displayServices, "DisplayServicesSetBrightness").map { unsafeBitCast($0, to: SetDisplay.self) }

    private static var builtInDisplay: CGDirectDisplayID {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        CGGetOnlineDisplayList(16, &ids, &count)
        return ids.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 } ?? CGMainDisplayID()
    }

    private func displayBrightness() -> Float? {
        var value: Float = 0
        guard let getDisplay, getDisplay(Self.builtInDisplay, &value) == 0 else { return nil }
        return value
    }

    // MARK: Keyboard backlight

    private typealias GetKeyboard = @convention(c) (AnyObject, Selector, UInt64) -> Float
    private typealias SetKeyboard = @convention(c) (AnyObject, Selector, Float, UInt64) -> Bool
    private static let getSelector = NSSelectorFromString("brightnessForKeyboard:")
    private static let setSelector = NSSelectorFromString("setBrightness:forKeyboard:")

    private struct Keyboard {
        let client: NSObject
        let id: UInt64
        let get: GetKeyboard
        let set: SetKeyboard
    }

    private lazy var keyboard: Keyboard? = {
        _ = dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_NOW)
        guard let type = NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type else { return nil }
        let client = type.init()
        let list = NSSelectorFromString("copyKeyboardBacklightIDs")
        guard [list, Self.getSelector, Self.setSelector].allSatisfy(client.responds),
              let ids = client.perform(list)?.takeRetainedValue() as? [NSNumber], let id = ids.first else { return nil }
        return Keyboard(
            client: client, id: id.uint64Value,
            get: unsafeBitCast(client.method(for: Self.getSelector), to: GetKeyboard.self),
            set: unsafeBitCast(client.method(for: Self.setSelector), to: SetKeyboard.self))
    }()

    // MARK: Keys

    private func mediaKey(_ key: Int) {
        for state in [0xA, 0xB] { // down, up
            NSEvent.otherEvent(
                with: .systemDefined, location: .zero, modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state << 8)),
                timestamp: 0, windowNumber: 0, context: nil, subtype: 8, data1: key << 16 | state << 8, data2: -1
            )?.cgEvent?.post(tap: .cghidEventTap)
        }
    }

    private func controlTab(shift: Bool) {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_Tab), keyDown: down)
            event?.flags = shift ? [.maskControl, .maskShift] : .maskControl
            event?.post(tap: .cghidEventTap)
        }
    }
}
