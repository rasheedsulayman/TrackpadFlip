import SwiftUI
import TrackpadFlipCore

@main
struct TrackpadFlipApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuView(controller: appDelegate.controller)
        } label: {
            Image(systemName: appDelegate.controller.isMirrored
                ? "rectangle.and.hand.point.up.left.fill"
                : "rectangle.and.hand.point.up.left")
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let controller = TrackpadController.live()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory) // menu bar only, no Dock icon
        controller.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller.restoreNormalOrientation()
    }
}
