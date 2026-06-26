import Foundation

/// A single captured clipboard item.
///
/// NOTE ON PERSISTENCE: the spec calls for SwiftData (`@Model`). SwiftData's macro
/// plugin ships only with full Xcode, which isn't installed on the build machine,
/// so for now `Clip` is a plain `Codable` class persisted to JSON by `ClipStore`.
/// The shape is kept SwiftData-compatible: when the project opens in Xcode for the
/// Mac App Store build, swapping to `@Model` is isolated to this file + `ClipStore`.
///
/// For images, only the metadata lives here — the bitmap is stored as a file in
/// the sandbox container (`Application Support/Stash/images/<uuid>.png`) and
/// referenced by `imageRelativePath`.
final class Clip: Codable, Identifiable {
    var id: UUID
    var typeRaw: String
    var content: String          // text / url / hex / newline-joined file paths ("" for images)
    var sourceApp: String?
    var sourceBundleID: String?
    var createdAt: Date
    var isPinned: Bool
    var unpinnedAt: Date?        // when last unpinned — 3h clock restarts from here (Phase 5)
    var contentHash: String      // for dedupe

    // Image-only metadata
    var imageRelativePath: String?
    var imageWidth: Int?
    var imageHeight: Int?
    var byteSize: Int?

    var type: ClipType {
        get { ClipType(rawValue: typeRaw) ?? .text }
        set { typeRaw = newValue.rawValue }
    }

    init(
        type: ClipType,
        content: String,
        sourceApp: String? = nil,
        sourceBundleID: String? = nil,
        contentHash: String,
        createdAt: Date = .now
    ) {
        self.id = UUID()
        self.typeRaw = type.rawValue
        self.content = content
        self.sourceApp = sourceApp
        self.sourceBundleID = sourceBundleID
        self.createdAt = createdAt
        self.isPinned = false
        self.unpinnedAt = nil
        self.contentHash = contentHash
    }

    /// One-line-ish preview text for the row.
    var preview: String {
        switch type {
        case .image:
            if let w = imageWidth, let h = imageHeight { return "\(w)×\(h)" }
            return "Image"
        case .file:
            return content
                .components(separatedBy: "\n")
                .map { ($0 as NSString).lastPathComponent }
                .joined(separator: ", ")
        default:
            return content
        }
    }
}
