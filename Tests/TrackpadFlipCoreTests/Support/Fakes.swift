import Foundation
@testable import TrackpadFlipCore

/// A multitouch device whose firmware orientation lives in memory.
final class FakeDevice: TrackpadDevice, @unchecked Sendable {
    let id: UInt64
    let isBuiltIn: Bool
    let productName: String?
    /// nil means the device doesn't answer the orientation report.
    var orientation: UInt8?
    /// IOReturn code `setOrientation` returns.
    var setStatus: Int32 = 0
    /// When false, `setOrientation` reports success but the firmware keeps its old value.
    var acceptsChanges = true
    private(set) var setCalls: [UInt8] = []

    init(id: UInt64 = 1, name: String? = "Magic Trackpad", isBuiltIn: Bool = false, orientation: UInt8? = 0) {
        self.id = id
        self.productName = name
        self.isBuiltIn = isBuiltIn
        self.orientation = orientation
    }

    func readOrientation() -> UInt8? { orientation }

    func setOrientation(_ rawValue: UInt8) -> Int32 {
        setCalls.append(rawValue)
        if setStatus == 0, acceptsChanges { orientation = rawValue }
        return setStatus
    }
}

struct FakeProvider: TrackpadDeviceProvider, @unchecked Sendable {
    var devices: [FakeDevice]

    func withDevices<Result>(_ body: ([any TrackpadDevice]) -> Result) -> Result {
        body(devices)
    }
}

/// Completes every sync straight away with `result`.
@MainActor
final class FakeSyncer: TrackpadSyncing {
    var result = SyncResult()
    private(set) var requests: [TrackpadOrientation?] = []
    private(set) var waitedRequests: [TrackpadOrientation?] = []

    func sync(to desired: TrackpadOrientation?, completion: @escaping @MainActor @Sendable (SyncResult) -> Void) {
        requests.append(desired)
        completion(result)
    }

    func syncAndWait(to desired: TrackpadOrientation?) -> SyncResult {
        waitedRequests.append(desired)
        return result
    }
}

@MainActor
final class FakeSettings: SettingsStoring {
    var isMirrored = false
}

@MainActor
final class FakeLoginItem: LoginItemControlling {
    var status: LoginItemStatus = .notRegistered
    var statusAfterRegister: LoginItemStatus = .enabled
    var error: Error?

    func register() throws {
        if let error { throw error }
        status = statusAfterRegister
    }

    func unregister() throws {
        if let error { throw error }
        status = .notRegistered
    }
}

@MainActor
final class FakeEventMonitor: DeviceEventMonitoring {
    private var handler: (@MainActor (DeviceEvent) -> Void)?
    private(set) var startCount = 0

    func start(handler: @escaping @MainActor (DeviceEvent) -> Void) {
        startCount += 1
        self.handler = handler
    }

    func send(_ event: DeviceEvent) {
        handler?(event)
    }
}

struct FakeError: LocalizedError {
    var errorDescription: String? { "Operation not permitted" }
}

extension Trackpad {
    static func magic(id: UInt64 = 1, _ orientation: TrackpadOrientation?) -> Trackpad {
        Trackpad(id: id, name: "Magic Trackpad", orientation: orientation)
    }
}

extension TrackpadController.Timing {
    /// No delays, and a watchdog too slow to fire during a test.
    static let immediate = Self(reconnectDelay: .zero, wakeDelay: .zero, watchdogInterval: .seconds(3600))
}

/// Polls `condition` until it holds or `timeout` passes.
@MainActor
func waitUntil(timeout: Duration = .seconds(2), _ condition: () -> Bool) async -> Bool {
    let deadline = ContinuousClock.now + timeout
    while !condition() {
        if ContinuousClock.now >= deadline { return false }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return true
}
