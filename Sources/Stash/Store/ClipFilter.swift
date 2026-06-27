import Foundation

/// The filter chips above the list: All · Pinned · Text · Links · Images · Colors · Code · Files.
enum ClipFilter: String, CaseIterable, Identifiable {
    case all, pinned, text, link, image, color, code, file

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all:    return "All"
        case .pinned: return "Pinned"
        case .text:   return "Text"
        case .link:   return "Links"
        case .image:  return "Images"
        case .color:  return "Colors"
        case .code:   return "Code"
        case .file:   return "Files"
        }
    }

    /// The clip type this filter selects, or nil for All / Pinned.
    var clipType: ClipType? {
        switch self {
        case .text:  return .text
        case .link:  return .link
        case .image: return .image
        case .color: return .color
        case .code:  return .code
        case .file:  return .file
        case .all, .pinned: return nil
        }
    }

    func count(in clips: [Clip]) -> Int {
        switch self {
        case .all:    return clips.count
        case .pinned: return clips.filter(\.isPinned).count
        default:      return clips.filter { $0.type == clipType }.count
        }
    }
}
