/// One connected multitouch device (trackpad, mouse or built-in trackpad).
public protocol TrackpadDevice {
    var id: UInt64 { get }
    var isBuiltIn: Bool { get }
    /// The product name from the IORegistry, e.g. "Magic Trackpad", if there is one.
    var productName: String? { get }

    /// The raw orientation stored in the firmware, or nil if the device doesn't support it.
    func readOrientation() -> UInt8?

    /// Asks the firmware to change orientation. Returns an IOReturn code (0 on success).
    func setOrientation(_ rawValue: UInt8) -> Int32
}

/// Supplies the multitouch devices that are connected right now.
public protocol TrackpadDeviceProvider: Sendable {
    /// Calls `body` with the connected devices. The devices are only valid inside `body`.
    func withDevices<Result>(_ body: ([any TrackpadDevice]) -> Result) -> Result
}
