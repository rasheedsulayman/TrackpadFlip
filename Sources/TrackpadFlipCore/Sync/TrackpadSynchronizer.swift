/// Decides which devices are external Magic Trackpads and brings their orientation in line
/// with the one requested.
public struct TrackpadSynchronizer: Sendable {
    static let unavailableMessage = "This version of macOS doesn't offer the trackpad orientation API."
    static let fallbackName = "Magic Trackpad"

    private let provider: (any TrackpadDeviceProvider)?

    /// - Parameter provider: nil when the multitouch framework couldn't be loaded.
    public init(provider: (any TrackpadDeviceProvider)?) {
        self.provider = provider
    }

    /// Finds every external Magic Trackpad and rotates any that don't match `desired`.
    /// Pass nil to only read. This blocks on device I/O, so call it off the main thread.
    public func sync(to desired: TrackpadOrientation?) -> SyncResult {
        guard let provider else { return SyncResult(error: Self.unavailableMessage) }

        return provider.withDevices { devices in
            var result = SyncResult()
            for device in devices where !device.isBuiltIn {
                // Only trackpads answer the orientation report, which also filters out most mice.
                guard var raw = device.readOrientation() else { continue }
                let name = device.productName ?? Self.fallbackName
                if name.localizedCaseInsensitiveContains("mouse") { continue }

                if let desired, raw != desired.rawValue {
                    let status = device.setOrientation(desired.rawValue)
                    if status == 0 {
                        raw = device.readOrientation() ?? raw
                        if raw != desired.rawValue {
                            result.error = "\(name) didn't accept the new orientation."
                        }
                    } else {
                        let code = String(UInt32(bitPattern: status), radix: 16)
                        result.error = "Couldn't rotate \(name) (error 0x\(code))."
                    }
                }

                result.trackpads.append(
                    Trackpad(id: device.id, name: name, orientation: TrackpadOrientation(rawValue: raw)))
            }
            return result
        }
    }
}
