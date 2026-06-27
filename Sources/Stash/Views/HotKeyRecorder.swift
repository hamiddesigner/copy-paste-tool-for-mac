import SwiftUI
import AppKit

/// Small recorder pill: shows the current combo, click to record a new one.
/// Captures the next modifier+key via a local event monitor (Esc cancels).
struct HotKeyRecorder: View {
    @ObservedObject var settings: SettingsStore

    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button { toggle() } label: {
            Text(recording ? "Press keys…" : settings.hotKey.displayString)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(recording ? Theme.accent : Theme.ink)
                .frame(minWidth: 54)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.black.opacity(0.28),
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(recording ? Theme.accentRing : Color.white.opacity(0.10),
                                      lineWidth: recording ? 1 : 0.5))
        }
        .buttonStyle(.plain)
        .onDisappear(perform: stop)
    }

    private func toggle() { recording ? stop() : start() }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { stop(); return nil } // Esc cancels
            if let shortcut = HotKeyShortcut.from(event: event) {
                settings.hotKey = shortcut
                stop()
            }
            return nil // swallow keys while recording
        }
    }

    private func stop() {
        recording = false
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
}
