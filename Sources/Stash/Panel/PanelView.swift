import SwiftUI

/// Root SwiftUI content of the floating panel — matches `stash-clipboard-preview.html`.
/// Phase 3: search + filter chips + Pinned/Recent list + the real `ClipRow`.
/// Interactions (click-to-copy, pin, context menu, keyboard, edit) land in Phase 4.
struct PanelView: View {
    @ObservedObject var store: ClipStore

    @State private var query = ""
    @State private var active: ClipFilter = .all
    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack(alignment: .top) {
            glass
            VStack(spacing: 0) {
                head
                FilterChips(clips: store.clips, active: $active)
                    .padding(.top, 3)
                    .padding(.bottom, 9)
                list
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(width: Theme.panelWidth, height: Theme.panelMaxHeight)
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

    // MARK: Glass

    private var glass: some View {
        ZStack {
            VisualEffectView(material: .hudWindow)
            Theme.panelFill
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.07), location: 0.0),
                    .init(color: .white.opacity(0.0),  location: 0.16)
                ],
                startPoint: .top, endPoint: .bottom)
        }
    }

    // MARK: Header

    private var head: some View {
        HStack(spacing: 8) {
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.ink3)
                TextField("Search your clips…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.ink)
                    .focused($searchFocused)
            }
            .frame(height: 36)
            .padding(.horizontal, 12)
            .background(Color.black.opacity(0.24),
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(searchFocused ? Theme.accentRing : Color.white.opacity(0.09),
                                  lineWidth: searchFocused ? 1 : 0.5))
            .shadow(color: searchFocused ? Theme.accentSoft : .clear, radius: 3)
            .animation(Theme.ease(0.3), value: searchFocused)

            gear
        }
        .padding(.horizontal, 11)
        .padding(.top, 11)
        .padding(.bottom, 7)
    }

    private var gear: some View {
        // Settings popover is wired in Phase 5.
        Image(systemName: "gearshape")
            .font(.system(size: 13))
            .foregroundStyle(Theme.ink2)
            .frame(width: 28, height: 28)
            .background(Color.white.opacity(0.05),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.5))
    }

    // MARK: List

    @ViewBuilder
    private var list: some View {
        if store.clips.isEmpty {
            readyState
        } else if filtered.isEmpty {
            noResults
        } else {
            ScrollView(showsIndicators: true) {
                LazyVStack(alignment: .leading, spacing: 2) {
                    if !pinned.isEmpty && active != .pinned {
                        sectionLabel("Pinned", subtitle: "· kept until you unpin", pinned: true)
                        ForEach(pinned) { row($0) }
                        if !recent.isEmpty {
                            sectionLabel("Recent", subtitle: nil, pinned: false)
                        }
                    }
                    ForEach(active == .pinned ? pinned : recent) { row($0) }
                }
                .padding(.horizontal, 8)
                .padding(.top, 2)
                .padding(.bottom, 8)
            }
        }
    }

    private func row(_ clip: Clip) -> some View {
        ClipRow(clip: clip, imageURL: store.imageURL(for: clip))
    }

    private func sectionLabel(_ title: String, subtitle: String?, pinned: Bool) -> some View {
        HStack(spacing: 6) {
            if pinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.ink3)
            }
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.9)
                .foregroundStyle(Theme.ink3)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.ink4)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    // MARK: Empty states

    private var readyState: some View {
        emptyBox(symbol: "doc.on.clipboard",
                 title: "Stash is ready",
                 message: "Copy something — it'll appear here.",
                 gradientTile: true)
    }

    private var noResults: some View {
        emptyBox(symbol: "magnifyingglass",
                 title: "No clips match",
                 message: query.isEmpty ? "Nothing in \(active.label) yet." : "Nothing matches “\(query)”.",
                 gradientTile: false)
    }

    private func emptyBox(symbol: String, title: String, message: String, gradientTile: Bool) -> some View {
        VStack(spacing: 14) {
            ZStack {
                if gradientTile {
                    RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                        .fill(Theme.accentGradient)
                        .frame(width: Theme.tileSize, height: Theme.tileSize)
                        .shadow(color: Theme.accentRing, radius: 10, y: 2)
                }
                Image(systemName: symbol)
                    .font(.system(size: gradientTile ? 17 : 22, weight: .medium))
                    .foregroundStyle(gradientTile ? AnyShapeStyle(.white) : AnyShapeStyle(Theme.ink3))
            }
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(message)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.ink3)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
    }

    // MARK: Filtering

    private var searched: [Clip] {
        guard !query.isEmpty else { return store.clips }
        let q = query.lowercased()
        return store.clips.filter { searchBlob($0).contains(q) }
    }

    private var filtered: [Clip] {
        switch active {
        case .all:    return searched
        case .pinned: return searched.filter(\.isPinned)
        default:      return searched.filter { $0.type == active.clipType }
        }
    }

    private var pinned: [Clip] { filtered.filter(\.isPinned) }
    private var recent: [Clip] { filtered.filter { !$0.isPinned } }

    private func searchBlob(_ clip: Clip) -> String {
        [clip.content, clip.sourceApp ?? "", clip.type.label, clip.preview]
            .joined(separator: " ")
            .lowercased()
    }
}
