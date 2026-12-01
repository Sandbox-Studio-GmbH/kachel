import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Konfiguration

struct StyleIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Stil"
    static let description = IntentDescription("Wähle den Look des Widgets.")

    @Parameter(title: "Stil", default: .dusk) var style: KachelStyle
    @Parameter(title: "Hintergrund", default: .standard) var background: BackgroundMode
}

struct WeatherIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Wetter"
    static let description = IntentDescription("Wähle Ort und Look des Widgets.")

    @Parameter(title: "Stil", default: .dusk) var style: KachelStyle
    @Parameter(title: "Ort", default: "Berlin") var city: String
    @Parameter(title: "Hintergrund", default: .standard) var background: BackgroundMode
}

// MARK: - Familien

enum Families {
    static func with(_ base: [WidgetFamily], xl: Bool = false) -> [WidgetFamily] {
        var f = base
        if xl {
            f.append(.systemExtraLarge)
            if #available(iOS 27.0, *) { f.append(.systemExtraLargePortrait) }
        }
        return f
    }
}

extension View {
    func kachelBackground(_ theme: Theme, _ mode: BackgroundMode = .standard) -> some View {
        containerBackground(for: .widget) { ModeBackground(mode: mode) { theme.background } }
    }
}

// MARK: - Uhr-Timeline (ein Eintrag pro Minute)

struct ClockEntry: TimelineEntry {
    let date: Date
    let style: KachelStyle
    var bg: BackgroundMode = .standard
}

struct ClockProvider: AppIntentTimelineProvider {
    var minutes = 120

    func placeholder(in context: Context) -> ClockEntry { ClockEntry(date: .now, style: .dusk) }
    func snapshot(for configuration: StyleIntent, in context: Context) async -> ClockEntry {
        ClockEntry(date: .now, style: configuration.style, bg: configuration.background)
    }
    func timeline(for configuration: StyleIntent, in context: Context) async -> Timeline<ClockEntry> {
        let entries = TimeText.minuteDates(count: minutes).map { ClockEntry(date: $0, style: configuration.style, bg: configuration.background) }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

struct TallClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelTall", intent: StyleIntent.self, provider: ClockProvider()) { e in
            TallClockEntryView(entry: e)
        }
        .configurationDisplayName("Tall Clock")
        .description("Schmale XXL-Ziffern mit Datum und Kalender.")
        .supportedFamilies(Families.with([.systemSmall, .systemMedium, .systemLarge], xl: true))
        .contentMarginsDisabled()
    }
}

struct TallClockEntryView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        TallClockView(date: entry.date, theme: entry.style.theme, family: family).clearAware().kachelBackground(entry.style.theme, entry.bg)
    }
}

struct FlipClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelFlip", intent: StyleIntent.self, provider: ClockProvider()) { e in
            FlipEntryView(entry: e)
        }
        .configurationDisplayName("Flip")
        .description("Klappzahlen mit Ziffern-Animation.")
        .supportedFamilies(Families.with([.systemSmall, .systemMedium, .systemLarge], xl: true))
        .contentMarginsDisabled()
    }
}

struct FlipEntryView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        FlipClockView(date: entry.date, theme: entry.style.theme, family: family).clearAware().kachelBackground(entry.style.theme, entry.bg)
    }
}

struct DotMatrixWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelMatrix", intent: StyleIntent.self, provider: ClockProvider()) { e in
            DotMatrixEntryView(entry: e)
        }
        .configurationDisplayName("Dot Matrix")
        .description("LED-Ziffern – die Punkte zählen die Minuten der Stunde.")
        .supportedFamilies(Families.with([.systemSmall, .systemMedium, .systemLarge], xl: true))
        .contentMarginsDisabled()
    }
}

struct DotMatrixEntryView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        DotMatrixView(date: entry.date, theme: entry.style.theme, family: family).clearAware().kachelBackground(entry.style.theme, entry.bg)
    }
}

struct WordClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelWord", intent: StyleIntent.self, provider: ClockProvider()) { e in
            WordEntryView(entry: e)
        }
        .configurationDisplayName("Wortuhr")
        .description("„Es ist kurz nach halb drei.“")
        .supportedFamilies(Families.with([.systemSmall, .systemMedium, .systemLarge], xl: true))
        .contentMarginsDisabled()
    }
}

struct WordEntryView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        WordClockView(date: entry.date, theme: entry.style.theme, family: family).clearAware().kachelBackground(entry.style.theme, entry.bg)
    }
}

struct AnalogWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelAnalog", intent: StyleIntent.self, provider: ClockProvider()) { e in
            AnalogEntryView(entry: e)
        }
        .configurationDisplayName("Bauhaus Analog")
        .description("Geometrische Zeiger, keine Ziffern.")
        .supportedFamilies([.systemSmall, .systemLarge, .accessoryCircular])
        .contentMarginsDisabled()
    }
}

struct AnalogEntryView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        AnalogClockView(date: entry.date, theme: entry.style.theme, family: family).clearAware().kachelBackground(entry.style.theme, entry.bg)
    }
}

// MARK: - Fortschritt (alle 5 Minuten)

struct ProgressProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ClockEntry { ClockEntry(date: .now, style: .dusk) }
    func snapshot(for configuration: StyleIntent, in context: Context) async -> ClockEntry {
        ClockEntry(date: .now, style: configuration.style, bg: configuration.background)
    }
    func timeline(for configuration: StyleIntent, in context: Context) async -> Timeline<ClockEntry> {
        let entries = TimeText.minuteDates(count: 180).enumerated()
            .filter { $0.offset % 5 == 0 }
            .map { ClockEntry(date: $0.element, style: configuration.style, bg: configuration.background) }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

struct ProgressWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelProgress", intent: StyleIntent.self, provider: ProgressProvider()) { e in
            ProgressEntryView(entry: e)
        }
        .configurationDisplayName("Fortschritt")
        .description("Wie viel von Tag, Woche, Monat und Jahr schon vorbei ist.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

struct ProgressEntryView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        DayProgressView(date: entry.date, theme: entry.style.theme, family: family).clearAware().kachelBackground(entry.style.theme, entry.bg)
    }
}

// MARK: - Kalender

struct CalendarEntry: TimelineEntry {
    let date: Date
    let style: KachelStyle
    var bg: BackgroundMode = .standard
    let events: [EventItem]
    let authorized: Bool
}

struct CalendarProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CalendarEntry {
        CalendarEntry(date: .now, style: .dusk, events: Sample.events, authorized: true)
    }
    func snapshot(for configuration: StyleIntent, in context: Context) async -> CalendarEntry {
        let auth = EventData.calendarAuthorized
        return CalendarEntry(date: .now, style: configuration.style, bg: configuration.background,
                             events: auth ? EventData.upcomingEvents(limit: 6) : Sample.events, authorized: true)
    }
    func timeline(for configuration: StyleIntent, in context: Context) async -> Timeline<CalendarEntry> {
        let auth = EventData.calendarAuthorized
        let entries = TimeText.minuteDates(count: 120).enumerated()
            .filter { $0.offset % 15 == 0 }
            .map { CalendarEntry(date: $0.element, style: configuration.style, bg: configuration.background,
                                 events: EventData.upcomingEvents(limit: 6, from: $0.element), authorized: auth) }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

struct CalendarWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelCalendar", intent: StyleIntent.self, provider: CalendarProvider()) { e in
            CalendarEntryView(entry: e)
        }
        .configurationDisplayName("Monat")
        .description("Monatsraster und deine nächsten Termine.")
        .supportedFamilies(Families.with([.systemSmall, .systemMedium, .systemLarge], xl: false))
        .contentMarginsDisabled()
    }
}

struct CalendarEntryView: View {
    let entry: CalendarEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        CalendarWidgetView(date: entry.date, theme: entry.style.theme, family: family,
                           events: entry.events, authorized: entry.authorized)
            .clearAware()
            .kachelBackground(entry.style.theme, entry.bg)
    }
}

// MARK: - Erinnerungen

struct RemindersEntry: TimelineEntry {
    let date: Date
    let style: KachelStyle
    var bg: BackgroundMode = .standard
    let items: [ReminderItem]
    let total: Int
    let authorized: Bool
}

struct RemindersProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> RemindersEntry {
        RemindersEntry(date: .now, style: .dusk, items: Sample.reminders, total: Sample.reminders.count, authorized: true)
    }
    func snapshot(for configuration: StyleIntent, in context: Context) async -> RemindersEntry {
        guard EventData.remindersAuthorized else {
            return RemindersEntry(date: .now, style: configuration.style, bg: configuration.background, items: Sample.reminders, total: Sample.reminders.count, authorized: true)
        }
        let r = await EventData.openReminders(limit: 12)
        return RemindersEntry(date: .now, style: configuration.style, bg: configuration.background, items: r.items, total: r.total, authorized: true)
    }
    func timeline(for configuration: StyleIntent, in context: Context) async -> Timeline<RemindersEntry> {
        let auth = EventData.remindersAuthorized
        let r = await EventData.openReminders(limit: 12)
        let entry = RemindersEntry(date: .now, style: configuration.style, bg: configuration.background, items: r.items, total: r.total, authorized: auth)
        return Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(30 * 60)))
    }
}

struct RemindersWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelReminders", intent: StyleIntent.self, provider: RemindersProvider()) { e in
            RemindersEntryView(entry: e)
        }
        .configurationDisplayName("Erinnerungen")
        .description("Offene Erinnerungen – direkt im Widget abhaken.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct RemindersEntryView: View {
    let entry: RemindersEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        RemindersWidgetView(theme: entry.style.theme, family: family, items: entry.items,
                            total: entry.total, authorized: entry.authorized) { item, label in
            AnyView(Button(intent: ToggleReminderIntent(reminderID: item.id)) { label }.buttonStyle(.plain))
        }
            .clearAware()
            .kachelBackground(entry.style.theme, entry.bg)
    }
}

// MARK: - Wetter

struct WeatherEntry: TimelineEntry {
    let date: Date
    let style: KachelStyle
    var bg: BackgroundMode = .standard
    let weather: WeatherSnapshot?
}

struct WeatherProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> WeatherEntry { WeatherEntry(date: .now, style: .dusk, weather: .sample) }
    func snapshot(for configuration: WeatherIntent, in context: Context) async -> WeatherEntry {
        if context.isPreview { return WeatherEntry(date: .now, style: configuration.style, bg: configuration.background, weather: .sample) }
        let w = try? await WeatherService.fetch(city: configuration.city)
        return WeatherEntry(date: .now, style: configuration.style, bg: configuration.background, weather: w ?? .sample)
    }
    func timeline(for configuration: WeatherIntent, in context: Context) async -> Timeline<WeatherEntry> {
        let w = try? await WeatherService.fetch(city: configuration.city)
        let retry: TimeInterval = w == nil ? 10 * 60 : 30 * 60
        return Timeline(entries: [WeatherEntry(date: .now, style: configuration.style, bg: configuration.background, weather: w)],
                        policy: .after(.now.addingTimeInterval(retry)))
    }
}

struct WeatherWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KachelWeather", intent: WeatherIntent.self, provider: WeatherProvider()) { e in
            WeatherEntryView(entry: e)
        }
        .configurationDisplayName("Wetter")
        .description("Temperatur, Zustand und die nächsten Stunden.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct WeatherEntryView: View {
    let entry: WeatherEntry
    @Environment(\.widgetFamily) var family
    var body: some View {
        WeatherWidgetView(theme: entry.style.theme, family: family, weather: entry.weather)
            .clearAware()
            .kachelBackground(entry.style.theme, entry.bg)
    }
}

// MARK: - Bundle

@main
struct KachelWidgetBundle: WidgetBundle {
    init() { if SystemGlass.enabled { DescriptorHook.install(styles: GlassKinds.styles) } }

    var body: some Widget {
        TransparentBundle().body
        LockBundleA().body
        LockBundleB().body
        CharacterBundleA().body
        CharacterBundleB().body
        ClassicBundle().body
    }
}

struct ClassicBundle: WidgetBundle {
    var body: some Widget {
        TallClockWidget()
        FlipClockWidget()
        DotMatrixWidget()
        WordClockWidget()
        AnalogWidget()
        CalendarWidget()
        WeatherWidget()
        RemindersWidget()
        ProgressWidget()
    }
}

/// Alle Kachel-Widget-Arten bekommen den transparenten Hintergrundstil des Systems.
enum GlassKinds {
    static let classic = ["KachelTall", "KachelFlip", "KachelMatrix", "KachelWord", "KachelAnalog",
                          "KachelCalendar", "KachelWeather", "KachelReminders", "KachelProgress"]
    static var styles: [String: Int] {
        Dictionary(uniqueKeysWithValues: (classic + VariantKind.allCases.map(\.widgetKind)).map { ($0, 3) })
    }
}

extension BackgroundMode: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hintergrund"
    static let caseDisplayRepresentations: [BackgroundMode: DisplayRepresentation] = [
        .standard: "Standard", .transparent: "Transparent", .frosted: "Milchglas",
    ]
}
