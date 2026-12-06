import Testing
@testable import TrackpadFlipCore

struct TrackpadSynchronizerTests {
    private func sync(_ devices: [FakeDevice], to desired: TrackpadOrientation?) -> SyncResult {
        TrackpadSynchronizer(provider: FakeProvider(devices: devices)).sync(to: desired)
    }

    @Test func readingDoesNotChangeAnything() {
        let trackpad = FakeDevice(orientation: 2)
        let result = sync([trackpad], to: nil)
        #expect(trackpad.setCalls.isEmpty)
        #expect(result == SyncResult(trackpads: [.magic(.upsideDown)]))
    }

    @Test func rotatesATrackpadThatDoesNotMatch() {
        let trackpad = FakeDevice(orientation: 0)
        let result = sync([trackpad], to: .upsideDown)
        #expect(trackpad.setCalls == [2])
        #expect(result == SyncResult(trackpads: [.magic(.upsideDown)]))
    }

    @Test func rotatesBackToNormal() {
        let trackpad = FakeDevice(orientation: 2)
        let result = sync([trackpad], to: .normal)
        #expect(trackpad.setCalls == [0])
        #expect(result.trackpads == [.magic(.normal)])
    }

    @Test func leavesAMatchingTrackpadAlone() {
        let trackpad = FakeDevice(orientation: 2)
        _ = sync([trackpad], to: .upsideDown)
        #expect(trackpad.setCalls.isEmpty)
    }

    @Test func ignoresBuiltInTrackpads() {
        let builtIn = FakeDevice(name: "Apple Internal Keyboard / Trackpad", isBuiltIn: true, orientation: 0)
        let result = sync([builtIn], to: .upsideDown)
        #expect(builtIn.setCalls.isEmpty)
        #expect(result.trackpads.isEmpty)
    }

    @Test func ignoresDevicesWithoutOrientationSupport() {
        let other = FakeDevice(name: "Some Device", orientation: nil)
        let result = sync([other], to: .upsideDown)
        #expect(other.setCalls.isEmpty)
        #expect(result.trackpads.isEmpty)
    }

    @Test func ignoresMice() {
        let mouse = FakeDevice(name: "Magic Mouse", orientation: 0)
        let result = sync([mouse], to: .upsideDown)
        #expect(mouse.setCalls.isEmpty)
        #expect(result.trackpads.isEmpty)
    }

    @Test func usesAGenericNameWhenTheDeviceHasNone() {
        let result = sync([FakeDevice(name: nil)], to: nil)
        #expect(result.trackpads.first?.name == "Magic Trackpad")
    }

    @Test func reportsFirmwareErrors() {
        let trackpad = FakeDevice(name: "Desk Trackpad", orientation: 0)
        trackpad.setStatus = Int32(bitPattern: 0xE000_02C7)
        let result = sync([trackpad], to: .upsideDown)
        #expect(result.error == "Couldn't rotate Desk Trackpad (error 0xe00002c7).")
        #expect(result.trackpads.first?.orientation == .normal)
    }

    @Test func reportsWhenTheFirmwareIgnoresTheChange() {
        let trackpad = FakeDevice(orientation: 0)
        trackpad.acceptsChanges = false
        let result = sync([trackpad], to: .upsideDown)
        #expect(result.error == "Magic Trackpad didn't accept the new orientation.")
        #expect(result.trackpads.first?.orientation == .normal)
    }

    @Test func showsUnrecognisedValuesAsUnknown() {
        let result = sync([FakeDevice(orientation: 7)], to: nil)
        #expect(result.trackpads == [.magic(nil)])
    }

    @Test func handlesSeveralDevicesAtOnce() {
        let first = FakeDevice(id: 1, orientation: 0)
        let second = FakeDevice(id: 2, orientation: 2)
        let builtIn = FakeDevice(id: 3, isBuiltIn: true)
        let result = sync([first, builtIn, second], to: .upsideDown)
        #expect(first.setCalls == [2])
        #expect(second.setCalls.isEmpty)
        #expect(result.trackpads == [.magic(id: 1, .upsideDown), .magic(id: 2, .upsideDown)])
        #expect(result.error == nil)
    }

    @Test func reportsWhenTheFrameworkIsUnavailable() {
        let result = TrackpadSynchronizer(provider: nil).sync(to: .upsideDown)
        #expect(result == SyncResult(error: TrackpadSynchronizer.unavailableMessage))
    }
}
