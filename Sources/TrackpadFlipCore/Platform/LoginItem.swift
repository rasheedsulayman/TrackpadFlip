import ServiceManagement

public enum LoginItemStatus: Sendable {
    case enabled
    case notRegistered
    /// Registered, but the user still has to allow it in System Settings.
    case requiresApproval
}

@MainActor
public protocol LoginItemControlling: AnyObject {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
}

/// Launch at login for this app, through `SMAppService`.
@MainActor
public final class MainAppLoginItem: LoginItemControlling {
    public init() {}

    public var status: LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        default: .notRegistered
        }
    }

    public func register() throws {
        try SMAppService.mainApp.register()
    }

    public func unregister() throws {
        try SMAppService.mainApp.unregister()
    }
}
