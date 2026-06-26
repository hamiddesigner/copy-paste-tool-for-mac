import Foundation
import AppKit

/// Owns the clip history and the in-memory `clips` array the panel observes.
/// Handles insert + consecutive-dedupe + image-file storage. (Pin / delete / search
/// / 3h-cleanup land in later phases.)
///
/// Persistence is JSON-to-disk for now (see `Clip` for why). The public API is the
/// same one a SwiftData-backed store would expose, so the later swap is contained.
@MainActor
final class ClipStore: ObservableObject {

    @Published private(set) var clips: [Clip] = []

    private let dir: URL
    private let imagesDir: URL
    private let storeURL: URL

    init() {
        let appSupport = (try? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true)) ?? FileManager.default.temporaryDirectory

        dir = appSupport.appendingPathComponent("Stash", isDirectory: true)
        imagesDir = dir.appendingPathComponent("images", isDirectory: true)
        storeURL = dir.appendingPathComponent("clips.json")

        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        load()
    }

    // MARK: Reads

    /// Absolute URL of an image clip's bitmap (Phase 3 thumbnails).
    func imageURL(for clip: Clip) -> URL? {
        guard let rel = clip.imageRelativePath else { return nil }
        return imagesDir.appendingPathComponent(rel)
    }

    // MARK: Writes

    func insert(_ captured: CapturedClip) {
        // Dedupe consecutive identical clips: if the newest clip matches, just
        // bump it to the top rather than storing a duplicate.
        if let newest = clips.first, newest.contentHash == captured.contentHash {
            newest.createdAt = .now
            clips.sort { $0.createdAt > $1.createdAt }
            save()
            log(captured, action: "dedup")
            return
        }

        let clip = Clip(
            type: captured.type,
            content: captured.content,
            sourceApp: captured.sourceAppName,
            sourceBundleID: captured.sourceBundleID,
            contentHash: captured.contentHash)

        if captured.type == .image, let data = captured.imageData {
            let name = "\(clip.id.uuidString).png"
            try? data.write(to: imagesDir.appendingPathComponent(name))
            clip.imageRelativePath = name
            clip.imageWidth = captured.imageWidth
            clip.imageHeight = captured.imageHeight
            clip.byteSize = data.count
        }

        clips.insert(clip, at: 0)
        save()
        log(captured, action: "saved")
    }

    // MARK: Persistence (JSON)

    private func load() {
        guard let data = try? Data(contentsOf: storeURL) else { clips = []; return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = (try? decoder.decode([Clip].self, from: data)) ?? []
        clips = decoded.sorted { $0.createdAt > $1.createdAt }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        do {
            let data = try encoder.encode(clips)
            try data.write(to: storeURL, options: .atomic)
        } catch {
            NSLog("[Stash] save failed: \(error)")
        }
    }

    // MARK: Debug logging (Phase 2 verification)

    private func log(_ c: CapturedClip, action: String) {
        let preview = c.content.isEmpty
            ? "[\(c.imageWidth ?? 0)×\(c.imageHeight ?? 0)]"
            : String(c.content.prefix(60)).replacingOccurrences(of: "\n", with: "⏎")
        let line = "[Stash] \(action) \(c.type.rawValue) from \(c.sourceAppName ?? "?") · \(preview)  (total: \(clips.count))"
        print(line)
        NSLog("%@", line)
    }
}
