import SwiftUI

/// Die fünf Kachel-Stile. Die AppEnum-Konformität liegt nur in der Widget-Extension.
enum KachelStyle: String, CaseIterable, Identifiable {
    case dusk, aurora, paper, bauhaus, phosphor

    var id: String { rawValue }

    var name: String {
        switch self {
        case .dusk: "Dusk"
        case .aurora: "Aurora"
        case .paper: "Paper"
        case .bauhaus: "Bauhaus"
        case .phosphor: "Phosphor"
        }
    }

    /// Passendes Wallpaper (Dateiname ohne Suffix).
    var wallpaper: String { self == .paper ? "paper" : rawValue }

    var theme: Theme { Theme(self) }
}

struct Theme {
    let style: KachelStyle
    let bgTop: Color
    let bgBottom: Color
    let fg: Color
    let acc: Color
    let acc2: Color
    let onAcc: Color
    let panel: Color
    let card: Color
    let cardFg: Color
    let isDark: Bool

    var dim: Color { fg.opacity(0.55) }
    var background: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var usesDotFont: Bool { style == .phosphor }

    init(_ s: KachelStyle) {
        style = s
        switch s {
        case .dusk:
            bgTop = Color(hex: 0x1F1A3D); bgBottom = Color(hex: 0x4A1E5C)
            fg = Color(hex: 0xF3F0EA); acc = Color(hex: 0xFF5A8A); acc2 = Color(hex: 0x8D8BFF); onAcc = .white
            panel = .white.opacity(0.08); card = Color(hex: 0x17151F); cardFg = Color(hex: 0xF3EFE6); isDark = true
        case .aurora:
            bgTop = Color(hex: 0x06142A); bgBottom = Color(hex: 0x0B3038)
            fg = .white; acc = Color(hex: 0x2EF2C3); acc2 = Color(hex: 0x9B7BFF); onAcc = Color(hex: 0x03201A)
            panel = .white.opacity(0.08); card = .black.opacity(0.35); cardFg = Color(hex: 0xEAFFF8); isDark = true
        case .paper:
            bgTop = Color(hex: 0xFCF9F3); bgBottom = Color(hex: 0xF1E9DC)
            fg = Color(hex: 0x1E1B17); acc = Color(hex: 0xE4572E); acc2 = Color(hex: 0x1F3A5F); onAcc = .white
            panel = .black.opacity(0.06); card = Color(hex: 0x1E1B17); cardFg = Color(hex: 0xF6F1E7); isDark = false
        case .bauhaus:
            bgTop = Color(hex: 0xEFE7D8); bgBottom = Color(hex: 0xEFE7D8)
            fg = Color(hex: 0x151515); acc = Color(hex: 0xE4572E); acc2 = Color(hex: 0x1F3A5F); onAcc = .white
            panel = .black.opacity(0.07); card = Color(hex: 0x1F3A5F); cardFg = Color(hex: 0xEFE7D8); isDark = false
        case .phosphor:
            bgTop = Color(hex: 0x05180B); bgBottom = Color(hex: 0x020805)
            fg = Color(hex: 0xA8FFBF); acc = Color(hex: 0x3DFF7A); acc2 = Color(hex: 0xFFD23D); onAcc = Color(hex: 0x021A08)
            panel = Color(hex: 0x50FF8C).opacity(0.08); card = .black.opacity(0.55); cardFg = Color(hex: 0x7DFF9F); isDark = true
        }
    }

    // MARK: Schriften

    /// Große Uhrzeit-Ziffern (schmal & hoch, bei Phosphor Dot-Matrix).
    func clock(_ size: CGFloat) -> Font { usesDotFont ? KFont.dot(size * 0.62) : KFont.tall(size) }
    /// Kräftige Display-Zeile (Wochentag etc.).
    func display(_ size: CGFloat) -> Font { usesDotFont ? KFont.dot(size * 0.8) : KFont.tallBold(size) }
    func ui(_ size: CGFloat, bold: Bool = false) -> Font { usesDotFont ? KFont.mono(size * 0.92, bold: bold) : KFont.ui(size, bold: bold) }
    func mono(_ size: CGFloat, bold: Bool = true) -> Font { KFont.mono(size, bold: bold) }
    func serif(_ size: CGFloat, italic: Bool = false) -> Font { usesDotFont ? KFont.dot(size * 0.62) : KFont.serif(size, italic: italic) }
}

enum KFont {
    static func tall(_ s: CGFloat) -> Font { .custom("BigShouldersDisplay-ExtraLight", fixedSize: s) }
    static func tallBold(_ s: CGFloat) -> Font { .custom("BigShouldersDisplay-Bold", fixedSize: s) }
    static func dot(_ s: CGFloat) -> Font { .custom("Doto-Black", fixedSize: s) }
    static func serif(_ s: CGFloat, italic: Bool = false) -> Font { .custom(italic ? "InstrumentSerif-Italic" : "InstrumentSerif-Regular", fixedSize: s) }
    static func mono(_ s: CGFloat, bold: Bool = true) -> Font { .custom(bold ? "JetBrainsMono-ExtraBold" : "JetBrainsMono-Medium", fixedSize: s) }
    static func ui(_ s: CGFloat, bold: Bool = false) -> Font { .custom(bold ? "SpaceGrotesk-Bold" : "SpaceGrotesk-Regular", fixedSize: s) }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}
