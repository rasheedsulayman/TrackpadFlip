/// What a sync found: the external trackpads and, if something went wrong, a message to show.
public struct SyncResult: Equatable, Sendable {
    public var trackpads: [Trackpad]
    public var error: String?

    public init(trackpads: [Trackpad] = [], error: String? = nil) {
        self.trackpads = trackpads
        self.error = error
    }
}
