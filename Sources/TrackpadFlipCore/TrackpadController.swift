import Foundation
import Observation

/// App state: the user's mirror choice, the connected trackpads, and launch at login.
///
/// The trackpad firmware forgets its orientation when it powers off or reconnects, so
/// besides applying the choice on toggle, the controller re-applies it when a trackpad
/// connects, after the Mac wakes, and on a slow timer while mirroring is on.
@MainActor
@Observable
public final class TrackpadController {
    public struct Timing: Sendable {
        /// Wait after a device connects before talking to it.
        public var reconnectDelay: Duration
        /// Wait after the Mac wakes before re-applying.
        public var wakeDelay: Duration
        /// How often to re-check while mirroring is on.
        public var watchdogInterval: Duration

        public init(reconnectDelay: Duration, wakeDelay: Duration, watchdogInterval: Duration) {
            self.reconnectDelay = reconnectDelay
            self.wakeDelay = wakeDelay
            self.watchdogInterval = watchdogInterval
        }

        public static let standard = Timing(
            reconnectDelay: .seconds(1), wakeDelay: .seconds(2), watchdogInterval: .seconds(10))
    }

    public private(set) var isMirrored: Bool
    public private(set) var trackpads: [Trackpad] = []
    public private(set) var trackpadError: String?
    public private(set) var launchAtLogin = false
    public private(set) var loginMessage: String?

    @ObservationIgnored private let syncer: any TrackpadSyncing
    @ObservationIgnored private let settings: any SettingsStoring
    @ObservationIgnored private let loginItem: any LoginItemControlling
    @ObservationIgnored private let eventMonitor: any DeviceEventMonitoring
    @ObservationIgnored private let timing: Timing
    @ObservationIgnored private(set) var pendingSync: Task<Void, Never>?
    @ObservationIgnored private(set) var watchdog: Task<Void, Never>?
    @ObservationIgnored private var started = false

    public init(
        syncer: any TrackpadSyncing,
        settings: any SettingsStoring,
        loginItem: any LoginItemControlling,
        eventMonitor: any DeviceEventMonitoring,
        timing: Timing = .standard
    ) {
        self.syncer = syncer
        self.settings = settings
        self.loginItem = loginItem
        self.eventMonitor = eventMonitor
        self.timing = timing
        isMirrored = settings.isMirrored
    }

    /// Applies the saved choice and starts watching for reconnects and wake. Safe to call twice.
    public func start() {
        guard !started else { return }
        started = true
        refreshLaunchAtLogin()
        eventMonitor.start { [weak self] event in self?.handle(event) }
        sync()
        updateWatchdog()
    }

    public func setMirrored(_ mirrored: Bool) {
        isMirrored = mirrored
        settings.isMirrored = mirrored
        sync()
        updateWatchdog()
    }

    /// Re-reads the trackpads, e.g. when the menu opens.
    public func refresh() {
        sync()
    }

    /// Runs as the app quits, so a mirrored trackpad isn't left mirrored with nothing managing it.
    public func restoreNormalOrientation() {
        guard isMirrored else { return }
        _ = syncer.syncAndWait(to: .normal)
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try loginItem.register()
            } else {
                try loginItem.unregister()
            }
            loginMessage = nil
        } catch {
            loginMessage = "Launch at login failed: \(error.localizedDescription)"
        }
        refreshLaunchAtLogin()
    }

    // MARK: - Internals

    func handle(_ event: DeviceEvent) {
        switch event {
        case .devicesChanged: scheduleSync(after: timing.reconnectDelay)
        case .didWake: scheduleSync(after: timing.wakeDelay)
        }
    }

    private func sync() {
        pendingSync?.cancel()
        syncer.sync(to: TrackpadOrientation(mirrored: isMirrored)) { [weak self] result in
            self?.apply(result)
        }
    }

    private func apply(_ result: SyncResult) {
        if trackpads != result.trackpads { trackpads = result.trackpads }
        if trackpadError != result.error { trackpadError = result.error }
    }

    private func scheduleSync(after delay: Duration) {
        pendingSync?.cancel()
        pendingSync = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.sync()
        }
    }

    private func updateWatchdog() {
        watchdog?.cancel()
        watchdog = nil
        guard started, isMirrored else { return }
        let interval = timing.watchdogInterval
        watchdog = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard !Task.isCancelled, let self else { return }
                self.sync()
            }
        }
    }

    private func refreshLaunchAtLogin() {
        let status = loginItem.status
        launchAtLogin = status != .notRegistered
        if status == .requiresApproval {
            loginMessage = "Allow Trackpad Flip in System Settings > General > Login Items."
        }
    }
}

extension TrackpadController {
    /// The controller wired to the real trackpad, UserDefaults, login items and system events.
    public static func live() -> TrackpadController {
        TrackpadController(
            syncer: QueuedTrackpadSyncer(
                synchronizer: TrackpadSynchronizer(provider: MultitouchSupportBackend.load())),
            settings: UserDefaultsSettings(),
            loginItem: MainAppLoginItem(),
            eventMonitor: SystemDeviceEventMonitor())
    }
}
