import Foundation
import IOKit

/// Runtime binding to Apple's private MultitouchSupport.framework.
///
/// The rotation happens inside the trackpad: `MTDeviceSetSurfaceOrientation(device, 0 | 2)`
/// sends HID feature report 0xDC to the firmware (0 = normal, 2 = rotated 180 degrees) and
/// notifies the driver, so the cursor, scrolling and gestures all follow. Reading report 0xDC
/// returns the current value. The setting outlives this process, but not the trackpad
/// powering off or reconnecting. Built-in MacBook trackpads don't support the report.
public final class MultitouchSupportBackend: TrackpadDeviceProvider, @unchecked Sendable {
    private typealias CreateListFn = @convention(c) () -> Unmanaged<CFArray>?
    private typealias IsBuiltInFn = @convention(c) (UnsafeRawPointer) -> Bool
    private typealias GetDeviceIDFn = @convention(c) (UnsafeRawPointer, UnsafeMutablePointer<UInt64>) -> Int32
    private typealias GetServiceFn = @convention(c) (UnsafeRawPointer) -> io_service_t
    private typealias SetOrientationFn = @convention(c) (UnsafeRawPointer, Int32) -> Int32
    private typealias GetReportFn = @convention(c) (
        UnsafeRawPointer, Int32, UnsafeMutableRawPointer, Int, UnsafeMutablePointer<UInt64>
    ) -> Int32

    private static let frameworkPath =
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
    private static let orientationReportID: Int32 = 0xDC

    private let createList: CreateListFn
    private let isBuiltIn: IsBuiltInFn
    private let getDeviceID: GetDeviceIDFn
    private let getService: GetServiceFn
    private let setOrientation: SetOrientationFn
    private let getReport: GetReportFn

    /// Returns nil if the framework, or any function this app needs, is missing.
    public static func load() -> MultitouchSupportBackend? {
        MultitouchSupportBackend()
    }

    private init?() {
        guard let handle = dlopen(Self.frameworkPath, RTLD_NOW) else { return nil }
        func load<T>(_ name: String, as _: T.Type) -> T? {
            dlsym(handle, name).map { unsafeBitCast($0, to: T.self) }
        }
        guard
            let createList = load("MTDeviceCreateList", as: CreateListFn.self),
            let isBuiltIn = load("MTDeviceIsBuiltIn", as: IsBuiltInFn.self),
            let getDeviceID = load("MTDeviceGetDeviceID", as: GetDeviceIDFn.self),
            let getService = load("MTDeviceGetService", as: GetServiceFn.self),
            let setOrientation = load("MTDeviceSetSurfaceOrientation", as: SetOrientationFn.self),
            let getReport = load("MTDeviceGetReport", as: GetReportFn.self)
        else { return nil }
        self.createList = createList
        self.isBuiltIn = isBuiltIn
        self.getDeviceID = getDeviceID
        self.getService = getService
        self.setOrientation = setOrientation
        self.getReport = getReport
    }

    public func withDevices<Result>(_ body: ([any TrackpadDevice]) -> Result) -> Result {
        guard let list = createList()?.takeRetainedValue() else { return body([]) }
        return withExtendedLifetime(list) {
            let devices: [any TrackpadDevice] = (0..<CFArrayGetCount(list)).compactMap { index in
                CFArrayGetValueAtIndex(list, index).map { Device(pointer: $0, backend: self) }
            }
            return body(devices)
        }
    }

    private struct Device: TrackpadDevice {
        let pointer: UnsafeRawPointer
        let backend: MultitouchSupportBackend

        var id: UInt64 {
            var id: UInt64 = 0
            _ = backend.getDeviceID(pointer, &id)
            return id
        }

        var isBuiltIn: Bool { backend.isBuiltIn(pointer) }
        var productName: String? { backend.productName(of: pointer) }

        func readOrientation() -> UInt8? { backend.readOrientation(of: pointer) }
        func setOrientation(_ rawValue: UInt8) -> Int32 { backend.setOrientation(pointer, Int32(rawValue)) }
    }

    private func readOrientation(of device: UnsafeRawPointer) -> UInt8? {
        var buffer = [UInt8](repeating: 0, count: 8)
        var length: UInt64 = 0
        let status = buffer.withUnsafeMutableBytes {
            getReport(device, Self.orientationReportID, $0.baseAddress!, $0.count, &length)
        }
        // Magic Trackpads answer with exactly one byte.
        return status == KERN_SUCCESS && length == 1 ? buffer[0] : nil
    }

    /// Walks up the IORegistry from the multitouch service to the first non-empty
    /// "Product" name, e.g. "Magic Trackpad".
    private func productName(of device: UnsafeRawPointer) -> String? {
        var entry = getService(device)
        guard entry != 0 else { return nil }
        IOObjectRetain(entry)
        for _ in 0..<8 {
            let value = IORegistryEntryCreateCFProperty(entry, "Product" as CFString, kCFAllocatorDefault, 0)
            if let name = value?.takeRetainedValue() as? String, !name.isEmpty {
                IOObjectRelease(entry)
                return name
            }
            var parent: io_registry_entry_t = 0
            let status = IORegistryEntryGetParentEntry(entry, kIOServicePlane, &parent)
            IOObjectRelease(entry)
            guard status == KERN_SUCCESS else { return nil }
            entry = parent
        }
        IOObjectRelease(entry)
        return nil
    }
}
