/// Orientation of a Magic Trackpad's touch surface, as stored in its firmware.
///
/// The raw values are the ones the firmware's orientation report (HID feature report 0xDC) uses.
public enum TrackpadOrientation: UInt8, Sendable {
    case normal = 0
    /// Rotated 180 degrees, for a trackpad that has been turned around.
    case upsideDown = 2

    public init(mirrored: Bool) {
        self = mirrored ? .upsideDown : .normal
    }
}
