import Testing
@testable import TrackpadFlipCore

@MainActor
struct QueuedTrackpadSyncerTests {
    @Test func deliversTheResultOnTheMainActor() async {
        let trackpad = FakeDevice(orientation: 0)
        let syncer = QueuedTrackpadSyncer(synchronizer: TrackpadSynchronizer(provider: FakeProvider(devices: [trackpad])))

        let result = await withCheckedContinuation { continuation in
            syncer.sync(to: .upsideDown) { result in
                MainActor.preconditionIsolated()
                continuation.resume(returning: result)
            }
        }

        #expect(result.trackpads == [.magic(.upsideDown)])
        #expect(trackpad.orientation == 2)
    }

    @Test func theLastRequestWins() async {
        let trackpad = FakeDevice(orientation: 0)
        let syncer = QueuedTrackpadSyncer(synchronizer: TrackpadSynchronizer(provider: FakeProvider(devices: [trackpad])))
        var completed: [TrackpadOrientation?] = []

        for desired: TrackpadOrientation in [.upsideDown, .normal, .upsideDown, .normal] {
            syncer.sync(to: desired) { result in completed.append(result.trackpads.first?.orientation) }
        }

        #expect(await waitUntil { completed.count == 4 })
        #expect(completed == [.upsideDown, .normal, .upsideDown, .normal])
        #expect(trackpad.orientation == 0)
    }

    @Test func syncAndWaitBlocksUntilDone() {
        let trackpad = FakeDevice(orientation: 2)
        let syncer = QueuedTrackpadSyncer(synchronizer: TrackpadSynchronizer(provider: FakeProvider(devices: [trackpad])))

        let result = syncer.syncAndWait(to: .normal)

        #expect(result.trackpads == [.magic(.normal)])
        #expect(trackpad.orientation == 0)
    }
}
