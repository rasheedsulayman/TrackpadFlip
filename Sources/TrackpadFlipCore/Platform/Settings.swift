import Foundation

@MainActor
public protocol SettingsStoring: AnyObject {
    var isMirrored: Bool { get set }
}

/// Settings saved in `UserDefaults`.
@MainActor
public final class UserDefaultsSettings: SettingsStoring {
    static let mirroredKey = "mirrored"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var isMirrored: Bool {
        get { defaults.bool(forKey: Self.mirroredKey) }
        set { defaults.set(newValue, forKey: Self.mirroredKey) }
    }
}
