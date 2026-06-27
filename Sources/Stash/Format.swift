import Foundation

/// Small display formatters used across the panel.
enum Format {

    /// Compact relative time, like the preview ("just now", "5m", "1h", "3h", "2d").
    static func relativeTime(_ date: Date, now: Date = Date()) -> String {
        let s = max(0, now.timeIntervalSince(date))
        switch s {
        case ..<5:      return "just now"
        case ..<60:     return "\(Int(s))s"
        case ..<3600:   return "\(Int(s / 60))m"
        case ..<86400:  return "\(Int(s / 3600))h"
        case ..<604800: return "\(Int(s / 86400))d"
        default:        return "\(Int(s / 604800))w"
        }
    }

    static func bytes(_ count: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        return formatter.string(fromByteCount: Int64(count))
    }
}
