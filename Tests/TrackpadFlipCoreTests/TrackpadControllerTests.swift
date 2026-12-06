import Testing
@testable import TrackpadFlipCore

@MainActor
struct TrackpadControllerTests {
    let syncer = FakeSyncer()
    let settings = FakeSettings()
    let loginItem = FakeLoginItem()
    let monitor = FakeEventMonitor()

    private func makeController(timing: TrackpadController.Timing = .immediate) -> TrackpadController {
        TrackpadController(syncer: syncer, settings: settings, loginItem: loginItem, eventMonitor: monitor, timing: timing)
    }

    // MARK: Mirroring

    @Test func startsWithTheSavedChoice() {
        settings.isMirrored = true
        #expect(makeController().isMirrored)
    }

    @Test func startAppliesTheSavedChoiceOnlyOnce() {
        settings.isMirrored = true
        let controller = makeController()

        controller.start()
        controller.start()

        #expect(syncer.requests == [.upsideDown])
        #expect(monitor.startCount == 1)
    }

    @Test func mirroringSavesTheChoiceAndRotatesTheTrackpad() {
        syncer.result = SyncResult(trackpads: [.magic(.upsideDown)])
        let controller = makeController()

        controller.setMirrored(true)

        #expect(controller.isMirrored)
        #expect(settings.isMirrored)
        #expect(syncer.requests == [.upsideDown])
        #expect(controller.trackpads == [.magic(.upsideDown)])
    }

    @Test func unmirroringPutsTheTrackpadBack() {
        settings.isMirrored = true
        let controller = makeController()

        controller.setMirrored(false)

        #expect(!settings.isMirrored)
        #expect(syncer.requests == [.normal])
    }

    @Test func refreshReappliesTheCurrentChoice() {
        settings.isMirrored = true
        makeController().refresh()
        #expect(syncer.requests == [.upsideDown])
    }

    @Test func showsAndClearsErrors() {
        let controller = makeController()

        syncer.result = SyncResult(error: "Couldn't rotate")
        controller.refresh()
        #expect(controller.trackpadError == "Couldn't rotate")

        syncer.result = SyncResult(trackpads: [.magic(.normal)])
        controller.refresh()
        #expect(controller.trackpadError == nil)
    }

    // MARK: Quitting

    @Test func quittingRestoresNormalWhenMirrored() {
        settings.isMirrored = true
        makeController().restoreNormalOrientation()
        #expect(syncer.waitedRequests == [.normal])
    }

    @Test func quittingDoesNothingWhenNotMirrored() {
        makeController().restoreNormalOrientation()
        #expect(syncer.waitedRequests.isEmpty)
    }

    // MARK: Re-applying

    @Test(arguments: [DeviceEvent.devicesChanged, .didWake])
    func reappliesAfterADeviceEvent(event: DeviceEvent) async {
        settings.isMirrored = true
        let controller = makeController()
        controller.start()

        monitor.send(event)
        await controller.pendingSync?.value

        #expect(syncer.requests == [.upsideDown, .upsideDown])
    }

    @Test func watchdogRunsOnlyWhileMirrored() {
        let controller = makeController()
        controller.start()
        #expect(controller.watchdog == nil)

        controller.setMirrored(true)
        #expect(controller.watchdog != nil)

        controller.setMirrored(false)
        #expect(controller.watchdog == nil)
    }

    @Test func watchdogReappliesPeriodically() async {
        settings.isMirrored = true
        let controller = makeController(timing: .init(
            reconnectDelay: .zero, wakeDelay: .zero, watchdogInterval: .milliseconds(10)))

        controller.start()

        #expect(await waitUntil { syncer.requests.count >= 3 })
        #expect(syncer.requests.allSatisfy { $0 == .upsideDown })
        controller.setMirrored(false)
    }

    // MARK: Launch at login

    @Test func readsLaunchAtLoginOnStart() {
        loginItem.status = .enabled
        let controller = makeController()
        controller.start()
        #expect(controller.launchAtLogin)
    }

    @Test func turnsLaunchAtLoginOnAndOff() {
        let controller = makeController()

        controller.setLaunchAtLogin(true)
        #expect(controller.launchAtLogin)
        #expect(controller.loginMessage == nil)

        controller.setLaunchAtLogin(false)
        #expect(!controller.launchAtLogin)
    }

    @Test func explainsWhenLaunchAtLoginFails() {
        loginItem.error = FakeError()
        let controller = makeController()

        controller.setLaunchAtLogin(true)

        #expect(!controller.launchAtLogin)
        #expect(controller.loginMessage == "Launch at login failed: Operation not permitted")
    }

    @Test func explainsWhenLaunchAtLoginNeedsApproval() {
        loginItem.statusAfterRegister = .requiresApproval
        let controller = makeController()

        controller.setLaunchAtLogin(true)

        #expect(controller.launchAtLogin)
        #expect(controller.loginMessage == "Allow Trackpad Flip in System Settings > General > Login Items.")
    }
}
