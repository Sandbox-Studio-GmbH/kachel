import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Konfiguration

struct LockCityIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Ort"
    static let description = IntentDescription("Für welchen Ort das Widget gilt.")
    @Parameter(title: "Ort", default: "Berlin") var city: String
}

struct LockCountdownIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Countdown"
    static let description = IntentDescription("Worauf das Widget herunterzählt.")
    @Parameter(title: "Ereignis", default: "") var title: String
    @Parameter(title: "Datum (leer = 24. Dezember)") var date: Date?
}

// MARK: - Timeline

struct LockEntry: TimelineEntry {
    let date: Date
    var data = LockData()
}

private func lockEntries(_ count: Int = 120, every step: Int = 1, data: LockData) -> Timeline<LockEntry> {
    let dates = TimeText.minuteDates(count: count).enumerated().filter { $0.offset % step == 0 }.map(\.element)
    return Timeline(entries: dates.map { LockEntry(date: $0, data: data) }, policy: .atEnd)
}

/// Uhrzeit-basierte Widgets (Wortuhr, Mond, Weltzeit, Dot Matrix, KW).
struct LockClockProvider: TimelineProvider {
    func placeholder(in context: Context) -> LockEntry { LockEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (LockEntry) -> Void) { completion(LockEntry(date: .now)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<LockEntry>) -> Void) {
        completion(lockEntries(data: LockData()))
    }
}

/// Termine, Kalender und Erinnerungen.
struct LockEventsProvider: TimelineProvider {
    func placeholder(in context: Context) -> LockEntry { LockEntry(date: .now, data: .sample) }
    func getSnapshot(in context: Context, completion: @escaping (LockEntry) -> Void) {
        if context.isPreview || !EventData.calendarAuthorized { completion(LockEntry(date: .now, data: .sample)); return }
        Task { completion(LockEntry(date: .now, data: await load())) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<LockEntry>) -> Void) {
        Task { completion(lockEntries(60, data: await load())) }
    }
    private func load() async -> LockData {
        var d = LockData()
        d.ctx.eventsAuthorized = EventData.calendarAuthorized
        d.ctx.events = EventData.upcomingEvents(limit: 6, from: Calendar.current.date(byAdding: .minute, value: -30, to: .now) ?? .now)
        d.remindersAuthorized = EventData.remindersAuthorized
        let r = await EventData.openReminders(limit: 4)
        d.reminders = r.items
        d.remindersTotal = r.total
        return d
    }
}

struct LockWeatherProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LockEntry { LockEntry(date: .now, data: .sample) }
    func snapshot(for c: LockCityIntent, in context: Context) async -> LockEntry {
        if context.isPreview { return LockEntry(date: .now, data: .sample) }
        var d = LockData(); d.weather = (try? await WeatherService.fetch(city: c.city)) ?? .sample
        return LockEntry(date: .now, data: d)
    }
    func timeline(for c: LockCityIntent, in context: Context) async -> Timeline<LockEntry> {
        var d = LockData(); d.weather = try? await WeatherService.fetch(city: c.city)
        return Timeline(entries: [LockEntry(date: .now, data: d)], policy: .after(.now.addingTimeInterval(d.weather == nil ? 600 : 1800)))
    }
}

struct LockSunProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LockEntry { LockEntry(date: .now) }
    func snapshot(for c: LockCityIntent, in context: Context) async -> LockEntry { LockEntry(date: .now, data: await load(c)) }
    func timeline(for c: LockCityIntent, in context: Context) async -> Timeline<LockEntry> { lockEntries(120, every: 5, data: await load(c)) }
    private func load(_ c: LockCityIntent) async -> LockData {
        var d = LockData()
        d.ctx.city = c.city
        if let geo = await GeoCache.coordinates(for: c.city) { d.ctx.sun = Astro.sunTimes(lat: geo.lat, lon: geo.lon) }
        return d
    }
}

struct LockCountdownProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LockEntry { LockEntry(date: .now) }
    func snapshot(for c: LockCountdownIntent, in context: Context) async -> LockEntry { LockEntry(date: .now, data: load(c)) }
    func timeline(for c: LockCountdownIntent, in context: Context) async -> Timeline<LockEntry> {
        let cal = Calendar.current
        let start = cal.startOfDay(for: .now)
        let dates = [Date.now] + (1...7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
        return Timeline(entries: dates.map { LockEntry(date: $0, data: load(c)) }, policy: .atEnd)
    }
    private func load(_ c: LockCountdownIntent) -> LockData {
        var d = LockData()
        d.ctx.countdownTitle = c.title.isEmpty ? L("Heiligabend") : c.title
        d.ctx.countdownDate = c.date ?? Astro.nextChristmasEve()
        return d
    }
}

// MARK: - Darstellung

struct LockEntryView: View {
    let kind: LockKind
    let entry: LockEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        LockView(kind: kind, date: entry.date, family: family, data: entry.data)
            .containerBackground(for: .widget) { Color.clear }
    }
}

enum LockConfig {
    static func clock(_ k: LockKind) -> some WidgetConfiguration {
        StaticConfiguration(kind: k.widgetKind, provider: LockClockProvider()) { LockEntryView(kind: k, entry: $0) }
            .configurationDisplayName(k.name).description(k.info).supportedFamilies(k.families)
    }
    static func events(_ k: LockKind) -> some WidgetConfiguration {
        StaticConfiguration(kind: k.widgetKind, provider: LockEventsProvider()) { LockEntryView(kind: k, entry: $0) }
            .configurationDisplayName(k.name).description(k.info).supportedFamilies(k.families)
    }
}

struct LockWordWidget: Widget { var body: some WidgetConfiguration { LockConfig.clock(.word) } }
struct LockMoonWidget: Widget { var body: some WidgetConfiguration { LockConfig.clock(.moon) } }
struct LockWorldWidget: Widget { var body: some WidgetConfiguration { LockConfig.clock(.world) } }
struct LockDotsWidget: Widget { var body: some WidgetConfiguration { LockConfig.clock(.dots) } }
struct LockWeekWidget: Widget { var body: some WidgetConfiguration { LockConfig.clock(.week) } }
struct LockNextWidget: Widget { var body: some WidgetConfiguration { LockConfig.events(.next) } }
struct LockCalendarWidget: Widget { var body: some WidgetConfiguration { LockConfig.events(.calendar) } }
struct LockRemindersWidget: Widget { var body: some WidgetConfiguration { LockConfig.events(.reminders) } }

struct LockWeatherWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: LockKind.weather.widgetKind, intent: LockCityIntent.self, provider: LockWeatherProvider()) { LockEntryView(kind: .weather, entry: $0) }
            .configurationDisplayName(LockKind.weather.name).description(LockKind.weather.info).supportedFamilies(LockKind.weather.families)
    }
}

struct LockSunWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: LockKind.sun.widgetKind, intent: LockCityIntent.self, provider: LockSunProvider()) { LockEntryView(kind: .sun, entry: $0) }
            .configurationDisplayName(LockKind.sun.name).description(LockKind.sun.info).supportedFamilies(LockKind.sun.families)
    }
}

struct LockCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: LockKind.countdown.widgetKind, intent: LockCountdownIntent.self, provider: LockCountdownProvider()) { LockEntryView(kind: .countdown, entry: $0) }
            .configurationDisplayName(LockKind.countdown.name).description(LockKind.countdown.info).supportedFamilies(LockKind.countdown.families)
    }
}

struct LockBundleA: WidgetBundle {
    var body: some Widget {
        LockWordWidget()
        LockNextWidget()
        LockCalendarWidget()
        LockWeatherWidget()
        LockMoonWidget()
        LockSunWidget()
    }
}

struct LockBundleB: WidgetBundle {
    var body: some Widget {
        LockCountdownWidget()
        LockRemindersWidget()
        LockWorldWidget()
        LockDotsWidget()
        LockWeekWidget()
    }
}
