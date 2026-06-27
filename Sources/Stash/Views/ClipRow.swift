import SwiftUI
import AppKit

/// A single clip tile: type tile/thumbnail + 2-line preview + meta + hover pin.
/// Phase 3 is display-only; click-to-copy, pin action, context menu and edit
/// arrive in Phase 4.
struct ClipRow: View {
    let clip: Clip
    let imageURL: URL?

    @State private var hovering = false

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            tile
            VStack(alignment: .leading, spacing: 4) {
                preview
                meta
            }
            Spacer(minLength: 0)
            pin
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.white.opacity(hovering ? 0.055 : 0))
        )
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .onHover { hovering = $0 }
        .animation(Theme.ease(0.18), value: hovering)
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
                    Image(nsImage: nsImage)
                        .resizable()
                        .scaledToFill()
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
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
        case .code:
            Text(clip.content)
                .font(.system(size: 12.5, design: .monospaced))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
        case .link:
            Text(clip.content)
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.typeLink)
                .lineLimit(2)
        case .image:
            Text("Image · \(clip.imageWidth ?? 0)×\(clip.imageHeight ?? 0)")
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
        default: // .file, .text
            Text(clip.preview)
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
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

    // MARK: Meta line

    private var meta: some View {
        HStack(spacing: 6) {
            Text(clip.sourceApp ?? clip.type.label)
                .fontWeight(.medium)
                .foregroundStyle(Theme.ink2)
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

    // MARK: Pin (visual only in Phase 3)

    private var pin: some View {
        Image(systemName: clip.isPinned ? "pin.fill" : "pin")
            .font(.system(size: 12, weight: .regular))
            .foregroundStyle(clip.isPinned ? Theme.accent : Theme.ink3)
            .frame(width: 26, height: 26)
            .opacity(clip.isPinned || hovering ? 1 : 0)
            .animation(Theme.ease(0.2), value: hovering)
    }
}
