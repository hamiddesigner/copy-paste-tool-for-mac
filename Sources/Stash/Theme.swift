import SwiftUI

/// Design tokens — pulled verbatim from `stash-clipboard-preview.html` (the visual
/// source of truth). Do not invent values; if the preview changes, update here.
enum Theme {

    // MARK: Accent
    static let accent      = Color(hex: 0x8AA2FF)
    static let accent2     = Color(hex: 0xA78BFF)
    static let accentSoft  = Color(hex: 0x8AA2FF, alpha: 0.18) // selected-row tint
    static let accentRing  = Color(hex: 0x8AA2FF, alpha: 0.55) // focus ring

    /// linear-gradient(160deg, accent, accent-2)
    static let accentGradient = LinearGradient(
        colors: [accent, accent2],
        startPoint: UnitPoint(x: 0.32, y: 0.0),
        endPoint:   UnitPoint(x: 0.68, y: 1.0)
    )

    // MARK: Ink (white levels)
    static let ink   = Color.white.opacity(0.95) // primary
    static let ink2  = Color.white.opacity(0.58) // secondary
    static let ink3  = Color.white.opacity(0.34) // tertiary
    static let ink4  = Color.white.opacity(0.16) // faint
    static let hairline = Color.white.opacity(0.12)

    // MARK: Type accent colors
    static let typeText  = Color(hex: 0xC2CADD)
    static let typeLink  = Color(hex: 0x6FA8FF)
    static let typeCode  = Color(hex: 0xF5C572)
    static let typeFile  = Color(hex: 0x8BE0C9)
    static let typeImage = Color(hex: 0xF49AC2)

    // MARK: Panel
    static let panelWidth:     CGFloat = 440
    static let panelMaxHeight: CGFloat = 380
    static let cornerRadius:   CGFloat = 18
    /// rgba(30,30,35,0.55) tint laid over the vibrancy
    static let panelFill = Color(red: 30/255, green: 30/255, blue: 35/255).opacity(0.55)

    // MARK: Radii
    static let itemRadius: CGFloat = 11
    static let tileRadius: CGFloat = 9
    static let tileSize:   CGFloat = 38

    // MARK: Motion — cubic-bezier(0.32, 0.72, 0, 1); never linear/ease-in-out.
    static func ease(_ duration: Double) -> Animation {
        .timingCurve(0.32, 0.72, 0, 1, duration: duration)
    }
    static let panelIn = ease(0.45)
}

extension Color {
    /// Hex literal initializer, e.g. `Color(hex: 0x8AA2FF)`.
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8)  & 0xFF) / 255,
            blue:  Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}
