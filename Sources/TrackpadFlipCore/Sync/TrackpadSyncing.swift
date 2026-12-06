import Foundation

/// Runs syncs away from the main thread.
@MainActor
public protocol TrackpadSyncing: AnyObject {
    /// Starts a sync and calls `completion` on the main actor with the result.
    func sync(to desired: TrackpadOrientation?, completion: @escaping @MainActor @Sendable (SyncResult) -> Void)

    /// Runs a sync and waits for it. Used while the app quits.
    func syncAndWait(to desired: TrackpadOrientation?) -> SyncResult
}

/// Runs syncs one at a time on a serial queue, in the order they were requested,
/// so the most recent request always decides the final orientation.
public final class QueuedTrackpadSyncer: TrackpadSyncing {
    private let synchronizer: TrackpadSynchronizer
    private let queue: DispatchQueue

    public init(
        synchronizer: TrackpadSynchronizer,
        queue: DispatchQueue = DispatchQueue(label: "TrackpadFlip.sync", qos: .userInitiated)
    ) {
        self.synchronizer = synchronizer
        self.queue = queue
    }

    public func sync(
        to desired: TrackpadOrientation?,
        completion: @escaping @MainActor @Sendable (SyncResult) -> Void
    ) {
        let synchronizer = synchronizer
        queue.async {
            let result = synchronizer.sync(to: desired)
            DispatchQueue.main.async {
                MainActor.assumeIsolated { completion(result) }
            }
        }
    }

    public func syncAndWait(to desired: TrackpadOrientation?) -> SyncResult {
        queue.sync { synchronizer.sync(to: desired) }
    }
}
