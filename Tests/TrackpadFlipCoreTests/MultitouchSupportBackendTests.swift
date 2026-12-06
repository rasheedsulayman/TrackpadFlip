import Testing
@testable import TrackpadFlipCore

/// Smoke tests against the real private framework. They only read, so they never change a
/// connected trackpad, and they pass on machines (like CI) with no trackpad attached.
struct MultitouchSupportBackendTests {
    @Test func loadsThePrivateFramework() {
        #expect(MultitouchSupportBackend.load() != nil, "MultitouchSupport.framework or a required function is missing")
    }

    @Test func readsConnectedTrackpadsWithoutErrors() {
        let result = TrackpadSynchronizer(provider: MultitouchSupportBackend.load()).sync(to: nil)
        #expect(result.error == nil)
    }
}
