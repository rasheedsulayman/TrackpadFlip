import AppKit
import IOKit

/// Moments when a trackpad may have lost its orientation.
public enum DeviceEvent: Sendable {
    /// A multitouch device connected or disconnected.
    case devicesChanged
    /// The Mac woke from sleep.
    case didWake
}

@MainActor
public protocol DeviceEventMonitoring: AnyObject {
    func start(handler: @escaping @MainActor (DeviceEvent) -> Void)
}

/// Reports multitouch devices appearing or disappearing (via IOKit) and the Mac waking.
@MainActor
public final class SystemDeviceEventMonitor: DeviceEventMonitoring {
    private var handler: (@MainActor (DeviceEvent) -> Void)?
    private var notificationPort: IONotificationPortRef?
    private var wakeObserver: NSObjectProtocol?

    public init() {}

    public func start(handler: @escaping @MainActor (DeviceEvent) -> Void) {
        guard self.handler == nil else { return }
        self.handler = handler
        watchMultitouchDevices()
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.handler?(.didWake) }
        }
    }

    private func watchMultitouchDevices() {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        notificationPort = port
        IONotificationPortSetDispatchQueue(port, .main)

        let callback: IOServiceMatchingCallback = { refcon, iterator in
            drain(iterator)
            guard let refcon else { return }
            let monitor = Unmanaged<SystemDeviceEventMonitor>.fromOpaque(refcon).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.handler?(.devicesChanged) }
        }
        // The monitor lives as long as the app, so an unretained reference is safe here.
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for type in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            let status = IOServiceAddMatchingNotification(
                port, type, IOServiceMatching("AppleMultitouchDevice"), callback, refcon, &iterator)
            if status == KERN_SUCCESS { drain(iterator) } // draining arms the notification
        }
    }
}

private func drain(_ iterator: io_iterator_t) {
    var service = IOIteratorNext(iterator)
    while service != 0 {
        IOObjectRelease(service)
        service = IOIteratorNext(iterator)
    }
}
