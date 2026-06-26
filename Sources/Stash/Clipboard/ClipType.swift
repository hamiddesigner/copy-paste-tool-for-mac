import SwiftUI

/// The kind of thing a clip holds. Drives the row tile, accent color and filter chips.
enum ClipType: String, Codable, CaseIterable, Identifiable {
    case text, link, color, code, image, file

    var id: String { rawValue }

    /// Singular label, e.g. context/menus.
    var label: String {
        switch self {
        case .text:  return "Text"
        case .link:  return "Link"
        case .color: return "Color"
        case .code:  return "Code"
        case .image: return "Image"
        case .file:  return "File"
        }
    }

    /// Plural label for filter chips.
    var pluralLabel: String {
        switch self {
        case .text:  return "Text"
        case .link:  return "Links"
        case .color: return "Colors"
        case .code:  return "Code"
        case .image: return "Images"
        case .file:  return "Files"
        }
    }

    /// SF Symbol shown in the row tile.
    var symbol: String {
        switch self {
        case .text:  return "text.alignleft"
        case .link:  return "link"
        case .color: return "drop.fill"
        case .code:  return "chevron.left.forwardslash.chevron.right"
        case .image: return "photo"
        case .file:  return "doc"
        }
    }

    /// Per-type accent (preview §5). Color clips render the actual swatch instead.
    var accent: Color {
        switch self {
        case .text:  return Theme.typeText
        case .link:  return Theme.typeLink
        case .code:  return Theme.typeCode
        case .file:  return Theme.typeFile
        case .image: return Theme.typeImage
        case .color: return Theme.accent
        }
    }
}
