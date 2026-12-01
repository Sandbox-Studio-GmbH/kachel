import SwiftUI
import WidgetKit
import UIKit

/// Die neuen Uhr-Charaktere und transparenten Varianten.
enum VariantKind: String, CaseIterable, Identifiable {
    case float, glass, stencil, outline, band
    case nixie, lcd, sun, orbit, poster, departures, binary, moon, sky, counter, world, countdown, ruler, hourglass

    var id: String { rawValue }
    var widgetKind: String { "KachelV." + rawValue }
    var isTransparent: Bool { [.float, .glass, .stencil, .outline, .band].contains(self) }

    var name: String { L(nameKey) }
    var info: String { L(infoKey) }

    private var nameKey: String {
        switch self {
        case .float: "Schwebend"
        case .glass: "Glas"
        case .stencil: "Schablone"
        case .outline: "Kontur"
        case .band: "Band"
        case .nixie: "Nixie"
        case .lcd: "LCD"
        case .sun: "Sonnenbogen"
        case .orbit: "Orbit"
        case .poster: "Poster"
        case .departures: "Abfahrt"
        case .binary: "Binär"
        case .moon: "Mond"
        case .sky: "Himmel"
        case .counter: "Zählwerk"
        case .world: "Weltzeit"
        case .countdown: "Countdown"
        case .ruler: "Lineal"
        case .hourglass: "Sanduhr"
        }
    }

    private var infoKey: String {
        switch self {
        case .float: "Nur schlanke Ziffern, direkt auf dem Wallpaper"
        case .glass: "Glas-Karte mit Lichtkante"
        case .stencil: "Die Uhrzeit ist aus der Karte ausgestanzt"
        case .outline: "Umrissziffern und ein Ring für die Minuten"
        case .band: "Ein Milchglas-Streifen, der Rest bleibt frei"
        case .nixie: "Glimmröhren mit warmem Glühen"
        case .lcd: "Siebensegment-Display mit Geistersegmenten"
        case .sun: "Die Sonne auf ihrem Tagesbogen, mit Resttageslicht"
        case .orbit: "Minuten innen, Stunden außen – wie im Sonnensystem"
        case .poster: "Plakat-Typografie mit rotem Punkt"
        case .departures: "Deine Termine als Abfahrtstafel"
        case .binary: "Stunden und Minuten in Bits"
        case .moon: "Mondphase, berechnet auf dem Gerät"
        case .sky: "Die Uhrzeit vor den Farben des Himmels"
        case .counter: "Mechanische Ziffernrollen"
        case .world: "Mehrere Städte mit Tag/Nacht-Leiste"
        case .countdown: "Tage bis zu deinem Ereignis"
        case .ruler: "Die Zeit läuft wie ein Maßband unter der Nadel"
        case .hourglass: "Der Sand der aktuellen Stunde rieselt"
        }
    }

    /// Größen für die Galerie (Extragroß hoch kommt auf dem Duo dazu).
    var families: [WidgetFamily] {
        switch self {
        case .float, .outline, .band, .sky: [.systemSmall, .systemMedium, .systemLarge]
        case .glass, .stencil, .lcd, .moon, .countdown: [.systemSmall, .systemMedium]
        case .nixie, .orbit: [.systemSmall, .systemMedium, .systemLarge]
        case .sun, .poster, .departures: [.systemMedium, .systemLarge]
        case .world: [.systemMedium, .systemLarge]
        case .counter, .ruler: [.systemMedium]
        case .binary, .hourglass: [.systemSmall]
        }
    }

    /// Unterstützt „Extragroß hoch“ (iPhone Duo, iOS 27).
    var supportsDuoPortrait: Bool { [.float, .nixie, .sun, .orbit, .poster, .departures].contains(self) }
}

/// Wallpaper hinter den transparenten Varianten.
enum WallpaperChoice: String, CaseIterable, Identifiable {
    case clear, translucent, aurora, dusk, flow, noir, paper, bauhaus, phosphor
    var id: String { rawValue }

    var name: String {
        switch self {
        case .clear: L("Transparent")
        case .translucent: L("Milchglas")
        case .aurora: "Aurora"
        case .dusk: "Dusk Dots"
        case .flow: "Flow"
        case .noir: "Noir"
        case .paper: "Paper Mesh"
        case .bauhaus: "Bauhaus"
        case .phosphor: "Phosphor"
        }
    }

    private static let cache = NSCache<NSString, UIImage>()

    var image: UIImage? {
        if let img = Self.cache.object(forKey: rawValue as NSString) { return img }
        guard let url = Bundle.main.url(forResource: "\(rawValue)-duo", withExtension: "jpg", subdirectory: "Wallpapers/thumbs")
                ?? Bundle.main.url(forResource: "\(rawValue)-duo", withExtension: "jpg", subdirectory: "thumbs"),
              let img = UIImage(contentsOfFile: url.path) else { return nil }
        Self.cache.setObject(img, forKey: rawValue as NSString)
        return img
    }
}

/// Daten, die manche Varianten brauchen.
struct VariantContext {
    var wallpaper: WallpaperChoice = .aurora
    var bg: BackgroundMode = .standard
    var city = "Berlin"
    var sun: Astro.SunTimes? = Astro.sunTimes(lat: Astro.berlin.lat, lon: Astro.berlin.lon)
    var events: [EventItem] = []
    var eventsAuthorized = true
    var countdownTitle = L("Heiligabend")
    var countdownDate = Astro.nextChristmasEve()

    static var sample: VariantContext {
        var c = VariantContext()
        c.events = Sample.departures
        return c
    }
}

enum Fam { case s, m, l, xlp }

extension WidgetFamily {
    var fam: Fam {
        switch self {
        case .systemSmall: .s
        case .systemMedium: .m
        case .systemLarge, .systemExtraLarge: .l
        default: .xlp
        }
    }
}

// MARK: - Einstieg: Inhalt & Hintergrund

struct VariantView: View {
    let kind: VariantKind
    let date: Date
    let family: WidgetFamily
    let ctx: VariantContext

    var body: some View {
        let f = family.fam
        switch kind {
        case .float: FloatingView(date: date, f: f)
        case .glass: GlassView(date: date, f: f)
        case .stencil: StencilView(date: date, f: f)
        case .outline: OutlineView(date: date, f: f)
        case .band: BandView(date: date, f: f)
        case .nixie: NixieView(date: date, f: f)
        case .lcd: LCDView(date: date, f: f)
        case .sun: SunArcView(date: date, f: f, ctx: ctx)
        case .orbit: OrbitView(date: date, f: f)
        case .poster: PosterView(date: date, f: f)
        case .departures: DeparturesView(date: date, f: f, ctx: ctx)
        case .binary: BinaryView(date: date)
        case .moon: MoonView(date: date, f: f)
        case .sky: SkyView(date: date, f: f)
        case .counter: CounterView(date: date)
        case .world: WorldView(date: date, f: f)
        case .countdown: CountdownView(date: date, f: f, ctx: ctx)
        case .ruler: RulerView(date: date)
        case .hourglass: HourglassView(date: date)
        }
    }
}

struct VariantBackground: View {
    let kind: VariantKind
    let date: Date
    let ctx: VariantContext

    var body: some View {
        switch kind {
        case .float, .glass, .stencil, .outline, .band:
            if (ctx.wallpaper == .clear || ctx.wallpaper == .translucent) && SystemGlass.enabled {
                ModeBackground(mode: ctx.wallpaper == .clear ? .transparent : .frosted) { Color.clear }
            } else if let img = (ctx.wallpaper.image ?? WallpaperChoice.aurora.image) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Color(hex: 0x10131C)
            }
        case .nixie:
            RadialGradient(colors: [Color(hex: 0x3A1D08), Color(hex: 0x120B07)], center: .bottom, startRadius: 0, endRadius: 320)
        case .lcd:
            LinearGradient(colors: [Color(hex: 0x34363D), Color(hex: 0x1F2025)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sun, .sky:
            let (a, b) = Astro.skyColors(date)
            LinearGradient(colors: [a, b], startPoint: .top, endPoint: .bottom)
        case .orbit:
            RadialGradient(colors: [Color(hex: 0x17204A), Color(hex: 0x070A1C)], center: .center, startRadius: 0, endRadius: 260)
        case .poster:
            Color(hex: 0xF1EDE4)
        case .departures:
            Color(hex: 0x0C0E11)
        case .binary:
            Color(hex: 0x0E1218)
        case .moon:
            RadialGradient(colors: [Color(hex: 0x1D2238), Color(hex: 0x07080F)], center: .topLeading, startRadius: 0, endRadius: 300)
        case .counter:
            LinearGradient(colors: [Color(hex: 0x3B3C42), Color(hex: 0x1B1C20)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .world:
            LinearGradient(colors: [Color(hex: 0xF4F1EA), Color(hex: 0xE7E1D4)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .countdown:
            LinearGradient(colors: [Color(hex: 0xA3122A), Color(hex: 0x5B0716)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .ruler:
            Color(hex: 0xF6D23A)
        case .hourglass:
            LinearGradient(colors: [Color(hex: 0xEFE3CF), Color(hex: 0xD9C6A5)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

// MARK: - Gemeinsame Bausteine

/// Mono-Versalien mit freier Farbe.
func capText(_ s: String, _ size: CGFloat = 10.5, _ color: Color = .white) -> some View {
    Text(L(s).uppercased()).font(KFont.mono(size)).tracking(size * 0.1).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.6)
}

/// Text als Umriss (8 versetzte Kopien, Mitte ausgestanzt).
struct OutlinedText: View {
    let text: String
    let font: Font
    var color: Color = .white
    var width: CGFloat = 1.6

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let a = Double(i) * .pi / 4
                Text(text).font(font).offset(x: cos(a) * width, y: sin(a) * width)
            }
            Text(text).font(font).blendMode(.destinationOut)
        }
        .foregroundStyle(color)
        .compositingGroup()
        .fixedSize()
    }
}

/// Großer Text, der im Layout nur `factor` seiner Größe belegt (enge Zeilen).
func bigText(_ s: String, _ font: Font, size: CGFloat, factor: CGFloat = 0.74, color: Color = .white) -> some View {
    Text(s).font(font).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.3)
        .contentTransition(.numericText())
        .tightLine(size * factor)
}
