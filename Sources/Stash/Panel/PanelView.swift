import SwiftUI

/// Root SwiftUI content of the floating panel.
///
/// Phase 1: glass chrome + empty state only. Search, chips and the clip list
/// arrive in Phase 3 — but the chrome (vibrancy, tint, sheen, hairline, radius)
/// is built now so it reads as native Apple glass from the start.
struct PanelView: View {
    var body: some View {
        ZStack {
            glass
            content
        }
        .frame(width: Theme.panelWidth, height: 300)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay {
            // 0.5px white-12% hairline border
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 0.5)
        }
        .overlay(alignment: .top) {
            // Soft inset top highlight
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1)
                .blur(radius: 0.5)
                .padding(.horizontal, 1)
        }
    }

    // MARK: Glass stack

    private var glass: some View {
        ZStack {
            VisualEffectView(material: .hudWindow)          // behind-window vibrancy
            Theme.panelFill                                 // rgba(30,30,35,0.55) tint
            LinearGradient(                                 // top sheen: white 7% → 0% over first 16%
                stops: [
                    .init(color: .white.opacity(0.07), location: 0.0),
                    .init(color: .white.opacity(0.0),  location: 0.16)
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
    }

    // MARK: Empty state (placeholder until Phase 2/3 wire up real clips)

    private var content: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                    .fill(Theme.accentGradient)
                    .frame(width: Theme.tileSize, height: Theme.tileSize)
                    .shadow(color: Theme.accentRing, radius: 10, y: 2)
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
            }
            VStack(spacing: 4) {
                Text("Stash is ready")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text("Copied items will appear here.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.ink3)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
    }
}
