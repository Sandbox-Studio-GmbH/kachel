import SwiftUI

/// Hintergrund eines Widgets: eigener Look, transparent (Wallpaper sichtbar) oder Milchglas.
enum BackgroundMode: String, CaseIterable, Identifiable {
    case standard, transparent, frosted
    var id: String { rawValue }

    var name: String {
        switch self {
        case .standard: L("Standard")
        case .transparent: L("Transparent")
        case .frosted: L("Milchglas")
        }
    }
}

/// Schalter für die System-Transparenz (nicht öffentlicher Hintergrundstil, siehe DescriptorHook).
enum SystemGlass {
    static var enabled: Bool {
        get { SharedStore.defaults.object(forKey: "systemGlass") as? Bool ?? false }
        set { SharedStore.defaults.set(newValue, forKey: "systemGlass") }
    }
}

/// Container-Hintergrund je nach Modus. Ohne System-Transparenz fällt alles auf den eigenen Look zurück.
struct ModeBackground<Standard: View>: View {
    let mode: BackgroundMode
    @ViewBuilder let standard: () -> Standard

    var body: some View {
        switch SystemGlass.enabled ? mode : .standard {
        case .standard: standard()
        case .transparent: Color.clear
        case .frosted: Color.white.opacity(0.16)
        }
    }
}
