/// A connected external Magic Trackpad.
public struct Trackpad: Identifiable, Equatable, Sendable {
    public let id: UInt64
    public let name: String
    /// nil when the firmware reports a value this app doesn't recognise.
    public let orientation: TrackpadOrientation?

    public init(id: UInt64, name: String, orientation: TrackpadOrientation?) {
        self.id = id
        self.name = name
        self.orientation = orientation
    }

    public var statusText: String {
        switch orientation {
        case .normal: "Normal"
        case .upsideDown: "Mirrored"
        case nil: "Unknown"
        }
    }
}
