import SwiftUI

/// Small frosted pill shown top-center of the panel ("Copied", "Pinned", …).
/// Triggered in Phase 4; built here so the chrome is ready.
struct ToastView: View {
    let text: String

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 6)
        .background {
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(Color(red: 20/255, green: 20/255, blue: 24/255).opacity(0.8))
            }
        }
        .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 0.5))
        .shadow(color: .black.opacity(0.5), radius: 12, y: 8)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
