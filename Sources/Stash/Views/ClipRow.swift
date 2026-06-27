import SwiftUI
import AppKit

/// A single clip tile: type tile/thumbnail + 2-line preview + meta + hover pin.
/// Phase 4: click-to-copy, pin action, inline edit, selection highlight.
struct ClipRow: View {
    let clip: Clip
    let imageURL: URL?
    var isSelected: Bool = false
    var isEditing: Bool = false
    var onCopy: () -> Void = {}
    var onTogglePin: () -> Void = {}
    var onCommitEdit: (String) -> Void = { _ in }
    var onCancelEdit: () -> Void = {}

    @State private var hovering = false
    @State private var pasting = false
    @State private var editText = ""
    @FocusState private var editFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func anim(_ duration: Double) -> Animation? { reduceMotion ? nil : Theme.ease(duration) }

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            tile
            if isEditing {
                editor
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    preview
                    meta
                }
            }
            Spacer(minLength: 0)
            pin
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(rowBackground)
        .overlay(rowBorder)
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .scaleEffect(pasting ? 0.96 : 1)
        .onHover { hovering = $0 }
        .onTapGesture { if !isEditing { triggerCopy() } }
        .animation(anim(0.18), value: hovering)
        .animation(anim(0.18), value: isSelected)
    }

    // MARK: Row background / border (hover + selection)

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: 11, style: .continuous)
            .fill(isSelected ? Theme.accentSoft
                  : Color.white.opacity(hovering ? 0.055 : 0))
    }

    @ViewBuilder
    private var rowBorder: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color(hex: 0x8AA2FF, alpha: 0.30), lineWidth: 0.5)
        }
    }

    private func triggerCopy() {
        if !reduceMotion {
            withAnimation(Theme.ease(0.1)) { pasting = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(Theme.ease(0.3)) { pasting = false }
            }
        }
        onCopy()
    }

    // MARK: Inline editor

    private var editor: some View {
        let mono = clip.type == .code || clip.type == .color
        return TextField("", text: $editText, axis: .vertical)
            .textFieldStyle(.plain)
            .lineLimit(1...4)
            .font(.system(size: mono ? 12.5 : 13.5, design: mono ? .monospaced : .default))
            .foregroundStyle(Theme.ink)
            .focused($editFocused)
            .onSubmit { onCommitEdit(editText.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .onExitCommand { onCancelEdit() }
            .onAppear { editText = clip.content; editFocused = true }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.3),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Theme.accentRing, lineWidth: 1))
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Tile

    @ViewBuilder
    private var tile: some View {
        switch clip.type {
        case .color: colorTile
        case .image: imageTile
        default:     iconTile
        }
    }

    private var iconTile: some View {
        RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
            .fill(Color.white.opacity(0.05))
            .frame(width: Theme.tileSize, height: Theme.tileSize)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5))
            .overlay(
                Image(systemName: clip.type.symbol)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(clip.type.accent))
    }

    private var colorTile: some View {
        let nsColor = ClipDetector.color(from: clip.content) ?? .systemBlue
        let color = Color(nsColor: nsColor)
        return RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
            .fill(color)
            .frame(width: Theme.tileSize, height: Theme.tileSize)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5))
            .shadow(color: color.opacity(0.33), radius: 9)
    }

    private var imageTile: some View {
        RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
            .fill(Color.white.opacity(0.05))
            .frame(width: Theme.tileSize, height: Theme.tileSize)
            .overlay {
                if let imageURL, let nsImage = NSImage(contentsOf: imageURL) {
                    Image(nsImage: nsImage).resizable().scaledToFill()
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.typeImage)
                }
            }
            .frame(width: Theme.tileSize, height: Theme.tileSize)
            .clipShape(RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.tileRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5))
    }

    // MARK: Preview text

    @ViewBuilder
    private var preview: some View {
        switch clip.type {
        case .color:
            Text(colorPreviewString)
                .font(.system(size: 12.5, design: .monospaced))
                .foregroundStyle(Theme.ink).lineLimit(1)
        case .code:
            Text(clip.content)
                .font(.system(size: 12.5, design: .monospaced))
                .foregroundStyle(Theme.ink).lineLimit(2)
        case .link:
            Text(clip.content)
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.typeLink).lineLimit(2)
        case .image:
            Text("Image · \(clip.imageWidth ?? 0)×\(clip.imageHeight ?? 0)")
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.ink).lineLimit(1)
        default:
            Text(clip.preview)
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.ink).lineLimit(2)
        }
    }

    private var colorPreviewString: String {
        let hex = clip.content.hasPrefix("#") ? clip.content.uppercased() : "#" + clip.content.uppercased()
        if let c = ClipDetector.color(from: clip.content) {
            let r = Int((c.redComponent * 255).rounded())
            let g = Int((c.greenComponent * 255).rounded())
            let b = Int((c.blueComponent * 255).rounded())
            return "\(hex)  ·  rgb(\(r), \(g), \(b))"
        }
        return hex
    }

    // MARK: Meta

    private var meta: some View {
        HStack(spacing: 6) {
            Text(clip.sourceApp ?? clip.type.label)
                .fontWeight(.medium).foregroundStyle(Theme.ink2)
            if let size = sizeText {
                dot
                Text(size)
            }
            dot
            Text(Format.relativeTime(clip.createdAt))
        }
        .font(.system(size: 11.5))
        .foregroundStyle(Theme.ink3)
        .lineLimit(1)
    }

    private var sizeText: String? {
        guard let bytes = clip.byteSize else { return nil }
        return Format.bytes(bytes)
    }

    private var dot: some View {
        Circle().fill(Theme.ink4).frame(width: 2, height: 2)
    }

    // MARK: Pin

    private var pin: some View {
        Button(action: onTogglePin) {
            Image(systemName: clip.isPinned ? "pin.fill" : "pin")
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(clip.isPinned ? Theme.accent : Theme.ink3)
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(hovering ? 0.10 : 0)))
        }
        .buttonStyle(.plain)
        .opacity(clip.isPinned || hovering || isSelected ? 1 : 0)
        .animation(anim(0.2), value: hovering)
        .animation(anim(0.2), value: isSelected)
    }
}
