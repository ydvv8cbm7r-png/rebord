import AudioToolbox
import CoreAudio
import CoreGraphics
import Foundation

/// Volume de la sortie audio actuelle (API publique d'Apple).
enum Volume {
    private static func address(_ selector: AudioObjectPropertySelector,
                                _ scope: AudioObjectPropertyScope) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private static func output() -> AudioObjectID? {
        var addr = address(kAudioHardwarePropertyDefaultOutputDevice, kAudioObjectPropertyScopeGlobal)
        var id = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
        return status == noErr && id != 0 ? id : nil
    }

    static func get() -> Float? {
        guard let id = output() else { return nil }
        var addr = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                           kAudioDevicePropertyScopeOutput)
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        return AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &value) == noErr ? value : nil
    }

    static func set(_ newValue: Float) -> Bool {
        guard let id = output() else { return false }
        var addr = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                           kAudioDevicePropertyScopeOutput)
        var value: Float32 = newValue
        let ok = AudioObjectSetPropertyData(
            id, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &value) == noErr
        // Coupe le son à zéro, le rétablit au-dessus. Sans effet si l'appareil ne le gère pas.
        var muteAddr = address(kAudioDevicePropertyMute, kAudioDevicePropertyScopeOutput)
        var mute: UInt32 = newValue <= 0 ? 1 : 0
        _ = AudioObjectSetPropertyData(
            id, &muteAddr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &mute)
        return ok
    }
}

/// Luminosité de l'écran intégré (framework PRIVÉ DisplayServices, chargé à l'exécution).
enum Brightness {
    private typealias Get = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
    private typealias Set = @convention(c) (UInt32, Float) -> Int32

    private static let lib = dlopen(
        "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY)

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        guard let lib = lib, let s = dlsym(lib, name) else { return nil }
        return unsafeBitCast(s, to: type)
    }

    private static func builtInDisplay() -> CGDirectDisplayID? {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &ids, &count) == .success else { return nil }
        return ids.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 }
    }

    static func get() -> Float? {
        guard let id = builtInDisplay(),
              let read = symbol("DisplayServicesGetBrightness", as: Get.self) else { return nil }
        var value: Float = 0
        return read(id, &value) == 0 ? value : nil
    }

    static func set(_ value: Float) -> Bool {
        guard let id = builtInDisplay(),
              let write = symbol("DisplayServicesSetBrightness", as: Set.self) else { return false }
        return write(id, value) == 0
    }
}
