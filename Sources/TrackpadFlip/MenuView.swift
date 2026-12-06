import SwiftUI
import TrackpadFlipCore

/// The panel that opens from the menu bar icon.
struct MenuView: View {
    let controller: TrackpadController

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            mirrorToggle
            Divider()
            trackpadList
            if let message = controller.trackpadError ?? controller.loginMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            launchAtLoginToggle
            quitButton
        }
        .padding(14)
        .frame(width: 300)
        .onAppear { controller.refresh() }
    }

    private var mirrorToggle: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Mirror trackpad")
                    .font(.headline)
                Text("For a Magic Trackpad turned upside down")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            Toggle("Mirror trackpad", isOn: Binding(
                get: { controller.isMirrored },
                set: { controller.setMirrored($0) }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
        }
    }

    @ViewBuilder
    private var trackpadList: some View {
        if controller.trackpads.isEmpty {
            Label("No Magic Trackpad connected", systemImage: "exclamationmark.circle")
                .foregroundStyle(.secondary)
        } else {
            ForEach(controller.trackpads) { trackpad in
                HStack(spacing: 8) {
                    Image(systemName: "rectangle.and.hand.point.up.left")
                        .foregroundStyle(.secondary)
                    Text(trackpad.name)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 8)
                    Text(trackpad.statusText)
                        .foregroundStyle(trackpad.orientation == .upsideDown ? Color.accentColor : .secondary)
                }
            }
        }
    }

    private var launchAtLoginToggle: some View {
        HStack {
            Text("Launch at login")
            Spacer()
            Toggle("Launch at login", isOn: Binding(
                get: { controller.launchAtLogin },
                set: { controller.setLaunchAtLogin($0) }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
        }
    }

    private var quitButton: some View {
        Button {
            NSApp.terminate(nil)
        } label: {
            HStack {
                Text("Quit Trackpad Flip")
                Spacer()
                Text("⌘Q").foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("q")
    }
}
