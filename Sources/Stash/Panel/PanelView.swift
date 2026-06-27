import SwiftUI

/// Root SwiftUI content of the floating panel — matches `stash-clipboard-preview.html`.
/// Phase 4 adds interactions: click-to-copy, pin, context menu, keyboard nav, inline edit.
struct PanelView: View {
    @ObservedObject var store: ClipStore
    @ObservedObject var settings: SettingsStore
    var onClose: () -> Void = {}

    @State private var query = ""
    @State private var active: ClipFilter = .all
    @State private var selIndex = 0
    @State private var editingID: UUID?
    @State private var toastText: String?
    @State private var toastToken = 0
    @State private var showSettings = false

    @FocusState private var focus: PanelFocus?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum PanelFocus: Hashable { case search, list }

    private func anim(_ duration: Double) -> Animation? { reduceMotion ? nil : Theme.ease(duration) }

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
        .overlay(alignment: .topTrailing) { settingsLayer }
        .overlay(alignment: .top) {
            if let toastText {
                ToastView(text: toastText).padding(.top, 9)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 0.5)
        }
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.06))
                .frame(height: 1).blur(radius: 0.5).padding(.horizontal, 1)
        }
        .focusable()
        .focused($focus, equals: .list)
        .focusEffectDisabled()
        .onKeyPress { handleKey($0) }
        .onAppear {
            DispatchQueue.main.async { focus = .list }
            if ProcessInfo.processInfo.environment["STASH_SHOW_SETTINGS"] == "1" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { showSettings = true }
            }
        }
        .onChange(of: query) { _, _ in selIndex = 0 }
        .onChange(of: active) { _, _ in selIndex = 0 }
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
                    .focused($focus, equals: .search)
                    .onExitCommand { focus = .list }
            }
            .frame(height: 36)
            .padding(.horizontal, 12)
            .background(Color.black.opacity(0.24),
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(focus == .search ? Theme.accentRing : Color.white.opacity(0.09),
                                  lineWidth: focus == .search ? 1 : 0.5))
            .shadow(color: focus == .search ? Theme.accentSoft : .clear, radius: 3)
            .animation(anim(0.3), value: focus)

            gear
        }
        .padding(.horizontal, 11)
        .padding(.top, 11)
        .padding(.bottom, 7)
    }

    private var gear: some View {
        Button {
            withAnimation(anim(0.25)) { showSettings.toggle() }
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 13))
                .foregroundStyle(showSettings ? Theme.ink : Theme.ink2)
                .rotationEffect(.degrees(showSettings ? 35 : 0))
                .frame(width: 28, height: 28)
                .background(Color.white.opacity(showSettings ? 0.10 : 0.05),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var settingsLayer: some View {
        if showSettings {
            ZStack(alignment: .topTrailing) {
                Color.black.opacity(0.001)
                    .contentShape(Rectangle())
                    .onTapGesture { withAnimation(anim(0.2)) { showSettings = false } }
                SettingsPopover(settings: settings)
                    .padding(.top, 46)
                    .padding(.trailing, 11)
                    .transition(.scale(scale: 0.96, anchor: .topTrailing).combined(with: .opacity))
            }
        }
    }

    // MARK: List

    @ViewBuilder
    private var list: some View {
        if store.clips.isEmpty {
            readyState
        } else if filtered.isEmpty {
            noResults
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        if !pinned.isEmpty && active != .pinned {
                            sectionLabel("Pinned", subtitle: "· kept until you unpin", pinned: true)
                            ForEach(pinned) { rowView($0) }
                            if !recent.isEmpty {
                                sectionLabel("Recent", subtitle: nil, pinned: false)
                            }
                        }
                        ForEach(active == .pinned ? pinned : recent) { rowView($0) }
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 2)
                    .padding(.bottom, 8)
                }
                .onChange(of: selIndex) { _, _ in
                    if let id = selectedClip?.id {
                        withAnimation(anim(0.2)) { proxy.scrollTo(id, anchor: .center) }
                    }
                }
            }
        }
    }

    private func rowView(_ clip: Clip) -> some View {
        ClipRow(
            clip: clip,
            imageURL: store.imageURL(for: clip),
            isSelected: clip.id == selectedClip?.id,
            isEditing: editingID == clip.id,
            onCopy: { copy(clip) },
            onTogglePin: { togglePin(clip) },
            onCommitEdit: { commitEdit(clip, $0) },
            onCancelEdit: { cancelEdit() })
        .id(clip.id)
        .contextMenu { contextMenu(clip) }
    }

    @ViewBuilder
    private func contextMenu(_ clip: Clip) -> some View {
        Button { copy(clip) } label: { Label("Copy", systemImage: "doc.on.doc") }
        Button { togglePin(clip) } label: {
            Label(clip.isPinned ? "Unpin" : "Pin to top",
                  systemImage: clip.isPinned ? "pin.slash" : "pin")
        }
        if clip.type != .image {
            Button { beginEdit(clip) } label: { Label("Edit", systemImage: "pencil") }
        }
        Divider()
        Button(role: .destructive) { delete(clip) } label: { Label("Delete", systemImage: "trash") }
    }

    private func sectionLabel(_ title: String, subtitle: String?, pinned: Bool) -> some View {
        HStack(spacing: 6) {
            if pinned {
                Image(systemName: "pin.fill").font(.system(size: 10)).foregroundStyle(Theme.ink3)
            }
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold)).tracking(0.9)
                .foregroundStyle(Theme.ink3)
            if let subtitle {
                Text(subtitle).font(.system(size: 11)).foregroundStyle(Theme.ink4)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8).padding(.top, 8).padding(.bottom, 4)
    }

    // MARK: Empty states

    private var readyState: some View {
        emptyBox(symbol: "doc.on.clipboard", title: "Stash is ready",
                 message: "Copy something — it'll appear here.",
                 gradientTile: true, hint: settings.hotKey.displayString)
    }

    private var noResults: some View {
        emptyBox(symbol: "magnifyingglass", title: "No clips match",
                 message: query.isEmpty ? "Nothing in \(active.label) yet." : "Nothing matches “\(query)”.",
                 gradientTile: false, hint: nil)
    }

    private func emptyBox(symbol: String, title: String, message: String,
                          gradientTile: Bool, hint: String?) -> some View {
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
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.ink)
                Text(message).font(.system(size: 12.5)).foregroundStyle(Theme.ink3)
                    .multilineTextAlignment(.center)
            }
            if let hint {
                HStack(spacing: 5) {
                    Text("Press").font(.system(size: 11)).foregroundStyle(Theme.ink4)
                    Text(hint)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Color.white.opacity(0.06),
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5))
                    Text("anytime").font(.system(size: 11)).foregroundStyle(Theme.ink4)
                }
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
    }

    // MARK: Actions

    private func copy(_ clip: Clip) {
        store.copyToClipboard(clip)
        showToast("Copied")
    }

    private func togglePin(_ clip: Clip) {
        let willPin = !clip.isPinned
        store.togglePin(clip)
        showToast(willPin ? "Pinned" : "Unpinned")
    }

    private func delete(_ clip: Clip) {
        store.delete(clip)
        showToast("Deleted")
        clampSelection()
    }

    private func beginEdit(_ clip: Clip) { editingID = clip.id }

    private func commitEdit(_ clip: Clip, _ text: String) {
        if !text.isEmpty { store.update(clip, content: text); showToast("Saved") }
        editingID = nil
        focus = .list
    }

    private func cancelEdit() {
        editingID = nil
        focus = .list
    }

    private func showToast(_ text: String) {
        toastToken += 1
        let token = toastToken
        withAnimation(anim(0.3)) { toastText = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            if token == toastToken {
                withAnimation(anim(0.3)) { toastText = nil }
            }
        }
    }

    // MARK: Keyboard

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        if editingID != nil { return .ignored } // the edit field owns keys

        if showSettings {
            if press.key == .escape { withAnimation(anim(0.2)) { showSettings = false }; return .handled }
            return .ignored
        }

        if press.modifiers.contains(.command) {
            if press.key == KeyEquivalent("p") {
                if let clip = selectedClip { togglePin(clip) }
                return .handled
            }
            return .ignored
        }

        switch press.key {
        case .upArrow:   moveSelection(-1); return .handled
        case .downArrow: moveSelection(1);  return .handled
        case .return:    if let clip = selectedClip { copy(clip) }; return .handled
        case .delete, .deleteForward:
            if let clip = selectedClip { delete(clip) }; return .handled
        case .escape:    onClose(); return .handled
        case KeyEquivalent("/"): focus = .search; return .handled
        default: return .ignored
        }
    }

    private func moveSelection(_ delta: Int) {
        let count = orderedVisible.count
        guard count > 0 else { return }
        selIndex = min(max(0, selIndex + delta), count - 1)
    }

    private func clampSelection() {
        selIndex = min(selIndex, max(0, orderedVisible.count - 1))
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
    private var orderedVisible: [Clip] { pinned + recent }

    private var selectedClip: Clip? {
        let visible = orderedVisible
        guard visible.indices.contains(selIndex) else { return nil }
        return visible[selIndex]
    }

    private func searchBlob(_ clip: Clip) -> String {
        [clip.content, clip.sourceApp ?? "", clip.type.label, clip.preview]
            .joined(separator: " ").lowercased()
    }
}
