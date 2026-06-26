import SwiftUI

/// Root SwiftUI content of the floating panel.
///
/// Phase 2: glass chrome + a simple live list of captured clips so capture is
/// visible without the Terminal. Phase 3 replaces the list with search, filter
/// chips, Pinned/Recent sections and the real `ClipRow`.
struct PanelView: View {
    @ObservedObject var store: ClipStore

    var body: some View {
        ZStack {
            glass
            content
        }
        .frame(width: Theme.panelWidth, height: 300)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 0.5)
        }
        .overlay(alignment: .top) {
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
            VisualEffectView(material: .hudWindow)
            Theme.panelFill
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.07), location: 0.0),
                    .init(color: .white.opacity(0.0),  location: 0.16)
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if store.clips.isEmpty {
            emptyState
        } else {
            clipList
        }
    }

    private var emptyState: some View {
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
                Text("Copy something — it'll appear here.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.ink3)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
    }

    private var clipList: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Recent")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(Theme.ink3)
                Spacer()
                Text("\(store.clips.count)")
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink3)
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 8)

            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(store.clips.prefix(40)) { clip in
                        clipRow(clip)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 10)
            }
        }
    }

    /// Minimal Phase-2 row (full `ClipRow` with thumbnails/meta/pin arrives in Phase 3).
    private func clipRow(_ clip: Clip) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(clip.type.accent.opacity(0.16))
                    .frame(width: 30, height: 30)
                Image(systemName: clip.type.symbol)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(clip.type.accent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(clip.preview)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(clip.sourceApp ?? clip.type.label)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.ink3)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Theme.itemRadius, style: .continuous)
                .fill(Color.white.opacity(0.001)) // hit area
        )
    }
}
