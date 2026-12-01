import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Konfiguration

extension WallpaperChoice: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hintergrund"
    static let caseDisplayRepresentations: [WallpaperChoice: DisplayRepresentation] = [
        .clear: "Transparent",
        .translucent: "Milchglas",
        .aurora: "Aurora", .dusk: "Dusk Dots", .flow: "Flow", .noir: "Noir",
        .paper: "Paper Mesh", .bauhaus: "Bauhaus", .phosphor: "Phosphor",
    ]
}

struct BackdropIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Hintergrund"
    static let description = IntentDescription("Transparent, Milchglas oder ein Kachel-Wallpaper.")
    @Parameter(title: "Hintergrund", default: .clear) var wallpaper: WallpaperChoice
}

struct SunIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Ort"
    static let description = IntentDescription("Für welchen Ort Sonnenauf- und -untergang berechnet werden.")
    @Parameter(title: "Ort", default: "Berlin") var city: String
    @Parameter(title: "Hintergrund", default: .standard) var background: BackgroundMode
}

struct ModeIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Hintergrund"
    static let description = IntentDescription("Eigener Look, transparent oder Milchglas.")
    @Parameter(title: "Hintergrund", default: .standard) var background: BackgroundMode
}

struct CountdownIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Countdown"
    static let description = IntentDescription("Worauf das Widget herunterzählt.")
    @Parameter(title: "Ereignis", default: "") var title: String
    @Parameter(title: "Datum (leer = 24. Dezember)") var date: Date?
    @Parameter(title: "Hintergrund", default: .standard) var background: BackgroundMode
}

// MARK: - Timeline

struct VariantEntry: TimelineEntry {
    let date: Date
    var ctx = VariantContext()
}

private func minuteEntries(_ count: Int = 120, every step: Int = 1, ctx: VariantContext) -> Timeline<VariantEntry> {
    let dates = TimeText.minuteDates(count: count).enumerated().filter { $0.offset % step == 0 }.map(\.element)
    return Timeline(entries: dates.map { VariantEntry(date: $0, ctx: ctx) }, policy: .atEnd)
}

/// Uhren, bei denen nur der Hintergrund einstellbar ist.
struct MinuteProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VariantEntry { VariantEntry(date: .now) }
    func snapshot(for c: ModeIntent, in context: Context) async -> VariantEntry {
        var ctx = VariantContext(); ctx.bg = c.background
        return VariantEntry(date: .now, ctx: ctx)
    }
    func timeline(for c: ModeIntent, in context: Context) async -> Timeline<VariantEntry> {
        var ctx = VariantContext(); ctx.bg = c.background
        return minuteEntries(ctx: ctx)
    }
}

/// Transparente Varianten: Wallpaper wählbar.
struct BackdropProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VariantEntry { VariantEntry(date: .now) }
    func snapshot(for c: BackdropIntent, in context: Context) async -> VariantEntry {
        var ctx = VariantContext(); ctx.wallpaper = c.wallpaper
        return VariantEntry(date: .now, ctx: ctx)
    }
    func timeline(for c: BackdropIntent, in context: Context) async -> Timeline<VariantEntry> {
        var ctx = VariantContext(); ctx.wallpaper = c.wallpaper
        return minuteEntries(ctx: ctx)
    }
}

struct SunProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VariantEntry { VariantEntry(date: .now) }
    func snapshot(for c: SunIntent, in context: Context) async -> VariantEntry {
        VariantEntry(date: .now, ctx: await ctx(c))
    }
    func timeline(for c: SunIntent, in context: Context) async -> Timeline<VariantEntry> {
        minuteEntries(ctx: await ctx(c))
    }
    private func ctx(_ c: SunIntent) async -> VariantContext {
        var ctx = VariantContext()
        ctx.city = c.city
        ctx.bg = c.background
        if let geo = await GeoCache.coordinates(for: c.city) {
            ctx.sun = Astro.sunTimes(lat: geo.lat, lon: geo.lon)
        }
        return ctx
    }
}

struct CountdownProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VariantEntry { VariantEntry(date: .now) }
    func snapshot(for c: CountdownIntent, in context: Context) async -> VariantEntry { VariantEntry(date: .now, ctx: ctx(c)) }
    func timeline(for c: CountdownIntent, in context: Context) async -> Timeline<VariantEntry> {
        // ein Eintrag jetzt und je einer zu jeder Mitternacht der nächsten Tage
        let cal = Calendar.current
        let start = cal.startOfDay(for: .now)
        let dates = [Date.now] + (1...7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
        return Timeline(entries: dates.map { VariantEntry(date: $0, ctx: ctx(c)) }, policy: .atEnd)
    }
    private func ctx(_ c: CountdownIntent) -> VariantContext {
        var ctx = VariantContext()
        ctx.bg = c.background
        ctx.countdownTitle = c.title.isEmpty ? L("Heiligabend") : c.title
        ctx.countdownDate = c.date ?? Astro.nextChristmasEve()
        return ctx
    }
}

struct DeparturesProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VariantEntry { VariantEntry(date: .now, ctx: .sample) }
    func snapshot(for c: ModeIntent, in context: Context) async -> VariantEntry {
        if context.isPreview || !EventData.calendarAuthorized { var s = VariantContext.sample; s.bg = c.background; return VariantEntry(date: .now, ctx: s) }
        return VariantEntry(date: .now, ctx: ctx(c))
    }
    func timeline(for c: ModeIntent, in context: Context) async -> Timeline<VariantEntry> {
        minuteEntries(60, ctx: ctx(c))
    }
    private func ctx(_ c: ModeIntent) -> VariantContext {
        var ctx = VariantContext()
        ctx.bg = c.background
        ctx.eventsAuthorized = EventData.calendarAuthorized
        ctx.events = EventData.upcomingEvents(limit: 16, from: Calendar.current.date(byAdding: .minute, value: -30, to: .now) ?? .now)
        return ctx
    }
}

// MARK: - Darstellung

struct VariantEntryView: View {
    let kind: VariantKind
    let entry: VariantEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VariantView(kind: kind, date: entry.date, family: family, ctx: entry.ctx)
            .clearAware()
            .containerBackground(for: .widget) {
                if kind.isTransparent {
                    VariantBackground(kind: kind, date: entry.date, ctx: entry.ctx)
                } else {
                    ModeBackground(mode: entry.ctx.bg) { VariantBackground(kind: kind, date: entry.date, ctx: entry.ctx) }
                }
            }
    }
}

enum VariantConfig {
    static func families(_ k: VariantKind) -> [WidgetFamily] {
        var f = k.families
        if k.supportsDuoPortrait, #available(iOS 27.0, *) { f.append(.systemExtraLargePortrait) }
        return f
    }

    static func clock(_ k: VariantKind) -> some WidgetConfiguration {
        AppIntentConfiguration(kind: k.widgetKind, intent: ModeIntent.self, provider: MinuteProvider()) { VariantEntryView(kind: k, entry: $0) }
            .configurationDisplayName(k.name).description(k.info)
            .supportedFamilies(families(k)).contentMarginsDisabled()
    }

    static func transparent(_ k: VariantKind) -> some WidgetConfiguration {
        AppIntentConfiguration(kind: k.widgetKind, intent: BackdropIntent.self, provider: BackdropProvider()) { VariantEntryView(kind: k, entry: $0) }
            .configurationDisplayName(k.name).description(k.info)
            .supportedFamilies(families(k)).contentMarginsDisabled()
    }
}

// MARK: - Widgets

struct FloatWidget: Widget { var body: some WidgetConfiguration { VariantConfig.transparent(.float) } }
struct GlassWidget: Widget { var body: some WidgetConfiguration { VariantConfig.transparent(.glass) } }
struct StencilWidget: Widget { var body: some WidgetConfiguration { VariantConfig.transparent(.stencil) } }
struct OutlineWidget: Widget { var body: some WidgetConfiguration { VariantConfig.transparent(.outline) } }
struct BandWidget: Widget { var body: some WidgetConfiguration { VariantConfig.transparent(.band) } }

struct NixieWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.nixie) } }
struct LCDWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.lcd) } }
struct OrbitWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.orbit) } }
struct PosterWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.poster) } }
struct BinaryWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.binary) } }
struct MoonWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.moon) } }
struct SkyWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.sky) } }
struct CounterWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.counter) } }
struct WorldWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.world) } }
struct RulerWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.ruler) } }
struct HourglassWidget: Widget { var body: some WidgetConfiguration { VariantConfig.clock(.hourglass) } }

struct SunWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: VariantKind.sun.widgetKind, intent: SunIntent.self, provider: SunProvider()) { VariantEntryView(kind: .sun, entry: $0) }
            .configurationDisplayName(VariantKind.sun.name).description(VariantKind.sun.info)
            .supportedFamilies(VariantConfig.families(.sun)).contentMarginsDisabled()
    }
}

struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: VariantKind.countdown.widgetKind, intent: CountdownIntent.self, provider: CountdownProvider()) { VariantEntryView(kind: .countdown, entry: $0) }
            .configurationDisplayName(VariantKind.countdown.name).description(VariantKind.countdown.info)
            .supportedFamilies(VariantConfig.families(.countdown)).contentMarginsDisabled()
    }
}

struct DeparturesWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: VariantKind.departures.widgetKind, intent: ModeIntent.self, provider: DeparturesProvider()) { VariantEntryView(kind: .departures, entry: $0) }
            .configurationDisplayName(VariantKind.departures.name).description(VariantKind.departures.info)
            .supportedFamilies(VariantConfig.families(.departures)).contentMarginsDisabled()
    }
}

// MARK: - Bundles

struct TransparentBundle: WidgetBundle {
    var body: some Widget {
        FloatWidget()
        GlassWidget()
        StencilWidget()
        OutlineWidget()
        BandWidget()
    }
}

struct CharacterBundleA: WidgetBundle {
    var body: some Widget {
        NixieWidget()
        SunWidget()
        OrbitWidget()
        PosterWidget()
        DeparturesWidget()
        LCDWidget()
        SkyWidget()
    }
}

struct CharacterBundleB: WidgetBundle {
    var body: some Widget {
        MoonWidget()
        WorldWidget()
        CountdownWidget()
        CounterWidget()
        RulerWidget()
        HourglassWidget()
        BinaryWidget()
    }
}
