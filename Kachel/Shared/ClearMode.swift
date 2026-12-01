import SwiftUI
import WidgetKit

/// „Klar“-Darstellung (iOS: getönter/klarer Homescreen = `widgetRenderingMode == .accented`).
/// In diesem Modus entfernt iOS den Hintergrund und färbt alle Inhalte einheitlich ein – es zählt nur noch die Deckkraft.
private struct KachelClearKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    var kachelClear: Bool {
        get { self[KachelClearKey.self] }
        set { self[KachelClearKey.self] = newValue }
    }
}

/// Überträgt den Darstellungsmodus des Widgets in `kachelClear`.
struct ClearAware: ViewModifier {
    @Environment(\.widgetRenderingMode) private var mode
    func body(content: Content) -> some View {
        content.environment(\.kachelClear, mode == .accented)
    }
}

/// Schatten nur bei voller Farbe – im Klar-Modus würde er zu hellem Schleier.
struct SoftShadow: ViewModifier {
    @Environment(\.kachelClear) private var clear
    let color: Color
    let radius: CGFloat
    let y: CGFloat
    func body(content: Content) -> some View {
        if clear { content } else { content.shadow(color: color, radius: radius, y: y) }
    }
}

extension View {
    func clearAware() -> some View { modifier(ClearAware()) }
    func softShadow(_ color: Color = .black.opacity(0.35), radius: CGFloat, y: CGFloat = 0) -> some View {
        modifier(SoftShadow(color: color, radius: radius, y: y))
    }
    /// Für Vorschauen: ahmt die Klar-Darstellung nach (alles weiß, nur Deckkraft bleibt).
    func emulateClear(_ on: Bool) -> some View {
        Group {
            if on { self.colorMultiply(.black).colorInvert() } else { self }
        }
    }
}
