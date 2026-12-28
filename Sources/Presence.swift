import CoreAudio
import CoreGraphics
import CoreMediaIO
import Foundation
import IOKit.pwr_mgt

// MARK: - ¿Estás delante del Mac? ¿En una reunión?
// Solo pregunta a macOS si algo está en uso. No abre la cámara ni el micrófono y no guarda nada.

struct PresenceReading: Equatable {
    var idle = 0.0          // segundos sin teclado ni ratón
    var meeting = false     // cámara o micrófono en uso
    var watching = false    // algo mantiene la pantalla encendida (un vídeo, una presentación)
}

enum Presence {
    static func read() -> PresenceReading {
        PresenceReading(idle: idleSeconds(), meeting: cameraInUse() || microphoneInUse(), watching: screenHeldOn())
    }

    static func idleSeconds() -> Double {
        guard let any = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
    }

    static func screenHeldOn() -> Bool {
        var ref: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsStatus(&ref) == kIOReturnSuccess,
              let d = ref?.takeRetainedValue() as? [String: Int] else { return false }
        return (d["PreventUserIdleDisplaySleep"] ?? 0) > 0 || (d["NoDisplaySleepAssertion"] ?? 0) > 0
    }

    // MARK: Cámara

    static func cameraInUse() -> Bool {
        var list = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
                                             mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                                             mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        var size: UInt32 = 0, used: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(system, &list, 0, nil, &size) == 0, size > 0 else { return false }
        var ids = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        guard CMIOObjectGetPropertyData(system, &list, 0, nil, size, &used, &ids) == 0 else { return false }
        return ids.contains { id in
            var a = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
                                              mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeWildcard),
                                              mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementWildcard))
            var on: UInt32 = 0, got: UInt32 = 0
            return CMIOObjectGetPropertyData(id, &a, 0, nil, UInt32(MemoryLayout<UInt32>.size), &got, &on) == 0 && on != 0
        }
    }

    // MARK: Micrófono

    private static func address(_ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: s, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func objects(_ s: AudioObjectPropertySelector) -> [AudioObjectID] {
        var a = address(s)
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(system, &a, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        return AudioObjectGetPropertyData(system, &a, 0, nil, &size, &ids) == noErr ? ids : []
    }

    private static func isOn(_ id: AudioObjectID, _ s: AudioObjectPropertySelector) -> Bool {
        var a = address(s), v: UInt32 = 0, size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(id, &a, 0, nil, &size, &v) == noErr && v != 0
    }

    private static func hasStreams(_ id: AudioObjectID, _ scope: AudioObjectPropertyScope) -> Bool {
        var a = address(kAudioDevicePropertyStreams, scope), size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(id, &a, 0, nil, &size) == noErr && size > 0
    }

    private static func bundle(_ id: AudioObjectID) -> String {
        var a = address(kAudioProcessPropertyBundleID)
        var name: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &a, 0, nil, &size, &name) == noErr, let n = name else { return "" }
        return (n.takeRetainedValue() as String).lowercased()
    }

    static func microphoneInUse() -> Bool {
        if #available(macOS 14.2, *) {
            // Qué programas graban. Siri escucha siempre, así que no cuenta.
            return objects(kAudioHardwarePropertyProcessObjectList).contains { p in
                guard isOn(p, kAudioProcessPropertyIsRunningInput) else { return false }
                let b = bundle(p)
                return !["com.apple.corespeech", "com.apple.siri", "com.apple.assistant"].contains { b.hasPrefix($0) }
            }
        }
        // En versiones anteriores solo se distinguen los dispositivos: valen los que son solo micrófono,
        // porque unos auriculares también aparecen en uso al escuchar música.
        return objects(kAudioHardwarePropertyDevices).contains {
            hasStreams($0, kAudioObjectPropertyScopeInput) && !hasStreams($0, kAudioObjectPropertyScopeOutput)
                && isOn($0, kAudioDevicePropertyDeviceIsRunningSomewhere)
        }
    }
}
