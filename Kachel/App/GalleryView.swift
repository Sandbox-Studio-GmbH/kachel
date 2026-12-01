import SwiftUI
import WidgetKit

/// Ein Eintrag in der Widget-Galerie der App.
struct CatalogItem: Identifiable {
    let id: String
    let name: String
    let info: String
    let families: [WidgetFamily]
    let view: (Date, Theme, WidgetFamily) -> AnyView
}

enum Catalog {
    static let items: [CatalogItem] = [
        CatalogItem(id: "tall", name: "Tall Clock", info: "Schmale XXL-Ziffern, Datum, Kalenderwoche",
                    families: [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge]) { d, t, f in
            AnyView(TallClockView(date: d, theme: t, family: f)) },
        CatalogItem(id: "flip", name: "Flip", info: "Klappzahlen mit Ziffern-Animation",
                    families: [.systemSmall, .systemMedium, .systemLarge]) { d, t, f in
            AnyView(FlipClockView(date: d, theme: t, family: f)) },
        CatalogItem(id: "matrix", name: "Dot Matrix", info: "LED-Ziffern – Punkte zählen die Minuten der Stunde",
                    families: [.systemSmall, .systemMedium, .systemLarge]) { d, t, f in
            AnyView(DotMatrixView(date: d, theme: t, family: f)) },
        CatalogItem(id: "word", name: "Wortuhr", info: "„Es ist kurz nach halb drei.“",
                    families: [.systemSmall, .systemMedium, .systemLarge]) { d, t, f in
            AnyView(WordClockView(date: d, theme: t, family: f)) },
        CatalogItem(id: "analog", name: "Bauhaus Analog", info: "Geometrische Zeiger, keine Ziffern",
                    families: [.systemSmall, .systemLarge]) { d, t, f in
            AnyView(AnalogClockView(date: d, theme: t, family: f)) },
        CatalogItem(id: "calendar", name: "Monat", info: "Monatsraster und die nächsten Termine",
                    families: [.systemSmall, .systemMedium, .systemLarge]) { d, t, f in
            AnyView(CalendarWidgetView(date: d, theme: t, family: f, events: Sample.events, authorized: true)) },
        CatalogItem(id: "weather", name: "Wetter", info: "Temperatur, Zustand, nächste Stunden",
                    families: [.systemSmall, .systemMedium]) { _, t, f in
            AnyView(WeatherWidgetView(theme: t, family: f, weather: .sample)) },
        CatalogItem(id: "reminders", name: "Erinnerungen", info: "Direkt im Widget abhaken",
                    families: [.systemSmall, .systemMedium]) { _, t, f in
            AnyView(RemindersWidgetView(theme: t, family: f, items: Sample.reminders, total: 5, authorized: true)) },
        CatalogItem(id: "progress", name: "Fortschritt", info: "Tag, Woche, Monat und Jahr in Prozent",
                    families: [.systemSmall, .systemMedium]) { d, t, f in
            AnyView(DayProgressView(date: d, theme: t, family: f)) },
    ]
}

/// Rendert ein Widget wie auf dem Homescreen (Hintergrund + abgerundete Ecken).
struct WidgetPreview: View {
    let item: CatalogItem
    let family: WidgetFamily
    let theme: Theme
    let date: Date
    var maxWidth: CGFloat = .infinity
    var clear = false

    var body: some View {
        let size = WidgetSize.of(family)
        let scale = min(1, maxWidth / size.width)
        item.view(date, theme, family)
            .environment(\.kachelClear, clear)
            .emulateClear(clear)
            .frame(width: size.width, height: size.height)
            .background { if clear { ClearGlass() } else { theme.background } }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
            .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
    }
}

/// Vorschau einer neuen Variante mit ihrem eigenen Hintergrund.
struct VariantPreview: View {
    let kind: VariantKind
    let family: WidgetFamily
    let date: Date
    var ctx: VariantContext = .sample
    var clear = false

    var body: some View {
        let size = WidgetSize.of(family)
        VariantView(kind: kind, date: date, family: family, ctx: ctx)
            .environment(\.kachelClear, clear)
            .emulateClear(clear)
            .frame(width: size.width, height: size.height)
            .background { if clear { ClearGlass() } else { VariantBackground(kind: kind, date: date, ctx: ctx) } }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
    }
}

/// Vorschau eines Sperrbildschirm-Widgets (weiß, wie im „Vibrant“-Modus).
struct LockPreview: View {
    let kind: LockKind
    let family: WidgetFamily
    let date: Date

    var body: some View {
        let size = WidgetSize.of(family)
        LockView(kind: kind, date: date, family: family, data: .sample)
            .frame(width: size.width, height: size.height)
            .foregroundStyle(.white)
            .environment(\.colorScheme, .dark)
            .padding(12)
            .background(LinearGradient(colors: [Color(hex: 0x2A2340), Color(hex: 0x15121F)], startPoint: .top, endPoint: .bottom),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// Nachgeahmtes iOS-Glas (Klar-Modus) über einem Wallpaper – nur für Vorschauen.
struct ClearGlass: View {
    var body: some View {
        ZStack {
            if let img = WallpaperChoice.dusk.image { Image(uiImage: img).resizable().scaledToFill().blur(radius: 14) }
            Color.white.opacity(0.12)
            RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1)
        }
    }
}

struct GalleryView: View {
    @Binding var style: KachelStyle

    var body: some View {
        let theme = style.theme
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header
                    TimelineView(.periodic(from: .now, by: 1)) { ctx in
                        LazyVStack(alignment: .leading, spacing: 30) {
                            groupTitle("Transparent", "Ziffern direkt auf deinem Wallpaper – jedes Widget kann auch „Transparent“ oder „Milchglas“.")
                            ForEach(VariantKind.allCases.filter(\.isTransparent)) { variantSection($0, date: ctx.date) }
                            groupTitle("Charaktere", "Jede Uhr mit eigenem Look und eigener Idee.")
                            ForEach(VariantKind.allCases.filter { !$0.isTransparent }) { variantSection($0, date: ctx.date) }
                            groupTitle("Sperrbildschirm", "Rund, rechteckig oder als Textzeile über der Uhrzeit.")
                            ForEach(LockKind.allCases) { lockSection($0, date: ctx.date) }
                            groupTitle("Klassiker", "In fünf Stilen – wähle hier zur Vorschau, auf dem Homescreen pro Widget.")
                            StylePicker(style: $style)
                            ForEach(Catalog.items) { item in
                                section(item, theme: theme, date: ctx.date)
                            }
                        }
                    }
                    howTo
                }
                .padding(.vertical, 20)
            }
            .background { Backdrop(style: style) }
            .navigationTitle("Kachel")
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Widgets, die man nicht bezahlen muss.")
                .font(KFont.tallBold(34))
                .foregroundStyle(.white)
            Text("Wähle einen Stil – auf dem Homescreen stellst du ihn pro Widget über „Widget bearbeiten“ ein.")
                .font(KFont.ui(15))
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(.horizontal, 20)
    }

    private func section(_ item: CatalogItem, theme: Theme, date: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L(item.name)).font(KFont.ui(19, bold: true)).foregroundStyle(.white)
                Text(L(item.info)).font(KFont.ui(14)).foregroundStyle(.white.opacity(0.65))
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(item.families, id: \.self) { fam in
                        VStack(alignment: .leading, spacing: 8) {
                            WidgetPreview(item: item, family: fam, theme: theme, date: date,
                                          maxWidth: fam == .systemExtraLarge ? 520 : .infinity)
                            Text(WidgetSize.name(fam).uppercased())
                                .font(KFont.mono(10))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
            }
        }
    }

    private func groupTitle(_ t: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L(t).uppercased()).font(KFont.tallBold(28)).foregroundStyle(.white)
            Text(L(sub)).font(KFont.ui(14)).foregroundStyle(.white.opacity(0.65))
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }

    private func variantSection(_ k: VariantKind, date: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(k.name).font(KFont.ui(19, bold: true)).foregroundStyle(.white)
                Text(k.info).font(KFont.ui(14)).foregroundStyle(.white.opacity(0.65))
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(k.families, id: \.self) { fam in
                        VStack(alignment: .leading, spacing: 8) {
                            VariantPreview(kind: k, family: fam, date: date)
                            Text(WidgetSize.name(fam).uppercased()).font(KFont.mono(10)).foregroundStyle(.white.opacity(0.55))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
            }
        }
    }

    private func lockSection(_ k: LockKind, date: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(k.name).font(KFont.ui(19, bold: true)).foregroundStyle(.white)
                Text(k.info).font(KFont.ui(14)).foregroundStyle(.white.opacity(0.65))
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(k.families, id: \.self) { fam in
                        VStack(alignment: .leading, spacing: 8) {
                            LockPreview(kind: k, family: fam, date: date)
                            Text(WidgetSize.name(fam).uppercased()).font(KFont.mono(10)).foregroundStyle(.white.opacity(0.55))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
            }
        }
    }

    private var howTo: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("So kommen die Widgets auf den Homescreen").font(KFont.ui(17, bold: true))
            Label("Homescreen lange drücken → „Bearbeiten“ → „Widget hinzufügen“", systemImage: "hand.tap")
            Label("„Kachel“ suchen, Widget und Größe auswählen", systemImage: "magnifyingglass")
            Label("Widget lange drücken → „Widget bearbeiten“ → Stil oder Hintergrund wählen", systemImage: "paintpalette")
            Label("iPhone Duo: Die großen Formate sind für den Widget-Screen gedacht", systemImage: "rectangle.split.2x1")
        }
        .font(KFont.ui(14))
        .foregroundStyle(.white.opacity(0.85))
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 20)
    }
}

struct StylePicker: View {
    @Binding var style: KachelStyle

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(KachelStyle.allCases) { s in
                    Button {
                        withAnimation(.snappy) { style = s }
                    } label: {
                        HStack(spacing: 7) {
                            Circle().fill(LinearGradient(colors: [s.theme.acc, s.theme.bgBottom], startPoint: .top, endPoint: .bottom))
                                .frame(width: 14, height: 14)
                            Text(s.name).font(KFont.ui(14, bold: true))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .foregroundStyle(style == s ? Color.black : .white)
                        .background(style == s ? AnyShapeStyle(Color.white) : AnyShapeStyle(.ultraThinMaterial), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

/// Wallpaper des aktuellen Stils als abgedunkelter Hintergrund.
struct Backdrop: View {
    let style: KachelStyle

    var body: some View {
        ZStack {
            Color(hex: 0x0B0B0E)
            if let img = Wallpapers.thumb(style.wallpaper, format: .iphone) {
                Image(uiImage: img).resizable().scaledToFill()
                    .overlay(Color.black.opacity(0.45))
                    .transition(.opacity)
                    .id(style)
            }
        }
        .ignoresSafeArea()
    }
}
