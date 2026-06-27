import Foundation
import AppKit

/// Owns the clip history and the in-memory `clips` array the panel observes.
/// Insert + consecutive-dedupe + image storage + the user actions (copy / pin /
/// delete / edit). Persistence is JSON-to-disk for now (see `Clip`); the public
/// API matches what a SwiftData-backed store would expose.
@MainActor
final class ClipStore: ObservableObject {

    @Published private(set) var clips: [Clip] = []

    /// Set by AppDelegate — lets a self-initiated clipboard write tell the monitor
    /// to ignore the resulting change (so copy-back doesn't re-capture itself).
    var suppressNextCapture: (() -> Void)?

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

    /// Absolute URL of an image clip's bitmap.
    func imageURL(for clip: Clip) -> URL? {
        guard let rel = clip.imageRelativePath else { return nil }
        return imagesDir.appendingPathComponent(rel)
    }

    // MARK: Capture insert

    func insert(_ captured: CapturedClip) {
        // Dedupe consecutive identical clips: bump the newest to the top instead.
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

    // MARK: User actions

    /// Writes the clip back to the system clipboard (then the user pastes with ⌘V).
    func copyToClipboard(_ clip: Clip) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch clip.type {
        case .image:
            if let url = imageURL(for: clip), let image = NSImage(contentsOf: url) {
                pb.writeObjects([image])
            }
        case .file:
            let urls = clip.content
                .components(separatedBy: "\n")
                .filter { !$0.isEmpty }
                .map { URL(fileURLWithPath: $0) as NSURL }
            if urls.isEmpty { pb.setString(clip.content, forType: .string) }
            else { pb.writeObjects(urls) }
        default:
            pb.setString(clip.content, forType: .string)
        }
        suppressNextCapture?() // don't re-capture our own write
    }

    func togglePin(_ clip: Clip) {
        clip.isPinned.toggle()
        clip.unpinnedAt = clip.isPinned ? nil : Date()
        objectWillChange.send() // in-place mutation of a reference type
        save()
    }

    func delete(_ clip: Clip) {
        if let url = imageURL(for: clip) { try? FileManager.default.removeItem(at: url) }
        clips.removeAll { $0.id == clip.id }
        save()
    }

    func update(_ clip: Clip, content: String) {
        clip.content = content
        clip.contentHash = ClipboardMonitor.sha(content)
        objectWillChange.send()
        save()
    }

    /// Deletes unpinned clips older than `maxAge`. Pinned clips are never removed;
    /// an unpinned-after-pin clip ages from `unpinnedAt`, otherwise from `createdAt`.
    @discardableResult
    func runCleanup(maxAge: TimeInterval = 3 * 3600) -> Int {
        let now = Date()
        let expired = clips.filter { clip in
            guard !clip.isPinned else { return false }
            let reference = clip.unpinnedAt ?? clip.createdAt
            return now.timeIntervalSince(reference) > maxAge
        }
        guard !expired.isEmpty else { return 0 }

        for clip in expired {
            if let url = imageURL(for: clip) { try? FileManager.default.removeItem(at: url) }
        }
        let ids = Set(expired.map(\.id))
        clips.removeAll { ids.contains($0.id) }
        save()
        return expired.count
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

    // MARK: Debug logging

    private func log(_ c: CapturedClip, action: String) {
        let preview = c.content.isEmpty
            ? "[\(c.imageWidth ?? 0)×\(c.imageHeight ?? 0)]"
            : String(c.content.prefix(60)).replacingOccurrences(of: "\n", with: "⏎")
        let line = "[Stash] \(action) \(c.type.rawValue) from \(c.sourceAppName ?? "?") · \(preview)  (total: \(clips.count))"
        print(line)
        NSLog("%@", line)
    }
}
