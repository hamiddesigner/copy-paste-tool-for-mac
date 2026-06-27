import SwiftUI

/// Frosted settings popover anchored under the gear (matches the preview's `.pop`).
struct SettingsPopover: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header("Privacy")
            toggleRow("Ignore password fields", "Skips concealed clipboard content",
                      isOn: $settings.ignorePasswordFields)
            toggleRow("Pause capture", "Incognito — stop recording temporarily",
                      isOn: $settings.pauseCapture)
            toggleRow("Auto-clear after 3 hours", "Pinned clips are never auto-deleted",
                      isOn: $settings.autoClear)
            toggleRow("Launch at login", "Run silently in the background",
                      isOn: $settings.launchAtLogin)

            Rectangle().fill(Color.white.opacity(0.10)).frame(height: 0.5)
                .padding(.horizontal, 6).padding(.vertical, 4)

            header("Shortcut")
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Open Stash").font(.system(size: 13)).foregroundStyle(Theme.ink)
                    Text("Summon the panel from anywhere").font(.system(size: 11)).foregroundStyle(Theme.ink3)
                }
                Spacer()
                HotKeyRecorder(settings: settings)
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
        }
        .padding(6)
        .frame(width: 248)
        .background(background)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 0.5))
        .shadow(color: .black.opacity(0.5), radius: 24, y: 12)
    }

    private var background: some View {
        ZStack {
            VisualEffectView(material: .hudWindow)
            Color(red: 34/255, green: 34/255, blue: 40/255).opacity(0.78)
        }
    }

    private func header(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .semibold)).tracking(0.8)
            .foregroundStyle(Theme.ink3)
            .padding(.horizontal, 10).padding(.top, 8).padding(.bottom, 4)
    }

    private func toggleRow(_ title: String, _ subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13)).foregroundStyle(Theme.ink)
                Text(subtitle).font(.system(size: 11)).foregroundStyle(Theme.ink3)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(Theme.accent)
                .controlSize(.small)
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
    }
}
