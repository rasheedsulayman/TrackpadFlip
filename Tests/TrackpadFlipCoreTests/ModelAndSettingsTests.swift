import Foundation
import Testing
@testable import TrackpadFlipCore

struct TrackpadOrientationTests {
    @Test func rawValuesMatchTheFirmware() {
        #expect(TrackpadOrientation.normal.rawValue == 0)
        #expect(TrackpadOrientation.upsideDown.rawValue == 2)
    }

    @Test func mapsTheMirrorChoice() {
        #expect(TrackpadOrientation(mirrored: true) == .upsideDown)
        #expect(TrackpadOrientation(mirrored: false) == .normal)
    }

    @Test(arguments: [
        (TrackpadOrientation?.some(.normal), "Normal"),
        (.some(.upsideDown), "Mirrored"),
        (nil, "Unknown"),
    ])
    func statusText(orientation: TrackpadOrientation?, expected: String) {
        #expect(Trackpad.magic(orientation).statusText == expected)
    }
}

@MainActor
struct UserDefaultsSettingsTests {
    @Test func savesTheMirrorChoice() throws {
        let suite = "TrackpadFlipTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let settings = UserDefaultsSettings(defaults: defaults)
        #expect(!settings.isMirrored)

        settings.isMirrored = true
        #expect(UserDefaultsSettings(defaults: defaults).isMirrored)
    }
}
