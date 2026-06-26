import Foundation
import AppKit

/// Classifies a copied string into a `ClipType`.
/// Order matters: color (most specific) → link → code → plain text.
enum ClipDetector {

    static func classify(_ text: String) -> ClipType {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if isColor(trimmed) { return .color }
        if isLink(trimmed)  { return .link }
        if isCode(text)     { return .code }
        return .text
    }

    // MARK: Color — hex (#RGB / #RGBA / #RRGGBB / #RRGGBBAA, with or without #) or rgb()/rgba()

    static func isColor(_ s: String) -> Bool {
        let hex = #"^#?([0-9A-Fa-f]{3}|[0-9A-Fa-f]{4}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$"#
        let rgb = #"^rgba?\(\s*\d{1,3}\s*,\s*\d{1,3}\s*,\s*\d{1,3}\s*(,\s*(0|1|0?\.\d+|\d{1,3}%)\s*)?\)$"#
        return matches(s, hex) || matches(s.lowercased(), rgb)
    }

    /// Normalizes any recognized color string to a `Color` for the swatch (Phase 3).
    static func color(from s: String) -> NSColor? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if matches(t, #"^#?([0-9A-Fa-f]{3}|[0-9A-Fa-f]{4}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$"#) {
            return colorFromHex(t)
        }
        return nil
    }

    private static func colorFromHex(_ raw: String) -> NSColor? {
        var hex = raw.hasPrefix("#") ? String(raw.dropFirst()) : raw
        // Expand shorthand (#RGB / #RGBA) to full form.
        if hex.count == 3 || hex.count == 4 {
            hex = hex.map { "\($0)\($0)" }.joined()
        }
        guard let value = UInt64(hex, radix: 16) else { return nil }
        let r, g, b, a: CGFloat
        if hex.count == 8 {
            r = CGFloat((value >> 24) & 0xFF) / 255
            g = CGFloat((value >> 16) & 0xFF) / 255
            b = CGFloat((value >> 8) & 0xFF) / 255
            a = CGFloat(value & 0xFF) / 255
        } else {
            r = CGFloat((value >> 16) & 0xFF) / 255
            g = CGFloat((value >> 8) & 0xFF) / 255
            b = CGFloat(value & 0xFF) / 255
            a = 1
        }
        return NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }

    // MARK: Link — the whole trimmed string is a single URL

    static func isLink(_ s: String) -> Bool {
        guard !s.isEmpty, !s.contains(" "), !s.contains("\n"), s.count < 2048 else { return false }
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return false
        }
        let ns = s as NSString
        let full = NSRange(location: 0, length: ns.length)
        guard let match = detector.firstMatch(in: s, options: [], range: full) else { return false }
        return match.range == full
    }

    // MARK: Code — lightweight heuristic so prose isn't misread as code

    static func isCode(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.count >= 3 else { return false }

        var score = 0
        let lines = t.components(separatedBy: .newlines)

        if lines.contains(where: { $0.hasPrefix("  ") || $0.hasPrefix("\t") }) { score += 2 }

        let symbols = Set("{}()[];<>=/")
        if t.filter({ symbols.contains($0) }).count >= 3 { score += 2 }

        let lower = t.lowercased()
        let keywords = ["func ", "def ", "class ", "import ", "const ", "let ", "var ",
                        "return ", "public ", "private ", "function", "=>", "->", "==",
                        "!=", "&&", "||", "</", "/>", "#include", "println", "console.log",
                        "print(", "system.out", "self.", "void ", "int ", "struct "]
        if keywords.contains(where: { lower.contains($0) }) { score += 2 }

        if lines.count >= 2 { score += 1 }

        return score >= 4
    }

    // MARK: Helper

    private static func matches(_ s: String, _ pattern: String) -> Bool {
        s.range(of: pattern, options: .regularExpression) != nil
    }
}
