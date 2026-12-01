import Foundation
import EventKit

// MARK: - Kalender & Erinnerungen (EventKit)

struct EventItem: Identifiable, Hashable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let allDay: Bool

    var timeLabel: String {
        if allDay { return L("Ganztägig") }
        let f = DateFormatter()
        f.dateFormat = TimeText.uses24h ? "HH:mm" : "h:mm a"
        return "\(f.string(from: start)) – \(f.string(from: end))"
    }
}

struct ReminderItem: Identifiable, Hashable {
    let id: String
    let title: String
    let done: Bool
}

enum EventData {
    static let store = EKEventStore()

    static var calendarAuthorized: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }
    static var remindersAuthorized: Bool { EKEventStore.authorizationStatus(for: .reminder) == .fullAccess }

    /// Termine von jetzt bis Ende morgen.
    static func upcomingEvents(limit: Int, from now: Date = .now) -> [EventItem] {
        guard calendarAuthorized else { return [] }
        let cal = Calendar.current
        let end = cal.date(byAdding: .day, value: 2, to: cal.startOfDay(for: now)) ?? now.addingTimeInterval(172_800)
        let predicate = store.predicateForEvents(withStart: now, end: end, calendars: nil)
        return store.events(matching: predicate)
            .sorted { $0.startDate < $1.startDate }
            .prefix(limit)
            .map { EventItem(id: $0.eventIdentifier ?? UUID().uuidString, title: $0.title ?? "Termin",
                             start: $0.startDate, end: $0.endDate, allDay: $0.isAllDay) }
    }

    static func openReminders(limit: Int) async -> (items: [ReminderItem], total: Int) {
        guard remindersAuthorized else { return ([], 0) }
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        let reminders: [EKReminder] = await withCheckedContinuation { cont in
            store.fetchReminders(matching: predicate) { cont.resume(returning: $0 ?? []) }
        }
        let sorted = reminders.sorted {
            ($0.dueDateComponents?.date ?? .distantFuture, $0.creationDate ?? .distantPast)
                < ($1.dueDateComponents?.date ?? .distantFuture, $1.creationDate ?? .distantPast)
        }
        let items = sorted.prefix(limit).map { ReminderItem(id: $0.calendarItemIdentifier, title: $0.title ?? "", done: false) }
        return (Array(items), reminders.count)
    }
}

// MARK: - Wetter (Open-Meteo, ohne API-Schlüssel)

struct WeatherSnapshot: Hashable {
    struct Hour: Hashable { let date: Date; let temp: Double; let code: Int; let isDay: Bool }
    let city: String
    let temp: Double
    let code: Int
    let isDay: Bool
    let high: Double
    let low: Double
    let hours: [Hour]

    var condition: String { L(WeatherCode.label(code)) }
    var symbol: String { WeatherCode.symbol(code, isDay: isDay) }

    static let sample = WeatherSnapshot(city: "Berlin", temp: 4, code: 2, isDay: true, high: 6, low: 1, hours: (1...5).map {
        Hour(date: Date().addingTimeInterval(Double($0) * 3600), temp: 4 + Double($0 % 3), code: [2, 3, 61, 3, 2][$0 - 1], isDay: true)
    })
}

enum WeatherCode {
    static func label(_ c: Int) -> String {
        switch c {
        case 0: "Klar"
        case 1, 2: "Leicht bewölkt"
        case 3: "Bedeckt"
        case 45, 48: "Nebel"
        case 51...57: "Nieselregen"
        case 61...67: "Regen"
        case 71...77: "Schnee"
        case 80...82: "Schauer"
        case 85, 86: "Schneeschauer"
        case 95...99: "Gewitter"
        default: "–"
        }
    }

    static func symbol(_ c: Int, isDay: Bool) -> String {
        switch c {
        case 0: isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51...57: "cloud.drizzle.fill"
        case 61...67: "cloud.rain.fill"
        case 71...77, 85, 86: "cloud.snow.fill"
        case 80...82: "cloud.heavyrain.fill"
        case 95...99: "cloud.bolt.rain.fill"
        default: "cloud.fill"
        }
    }
}

enum WeatherService {
    private struct Geo: Decodable { struct R: Decodable { let name: String; let latitude: Double; let longitude: Double }; let results: [R]? }
    private struct Forecast: Decodable {
        struct Current: Decodable { let temperature_2m: Double; let weather_code: Int; let is_day: Int }
        struct Daily: Decodable { let temperature_2m_max: [Double]; let temperature_2m_min: [Double] }
        struct Hourly: Decodable { let time: [Double]; let temperature_2m: [Double]; let weather_code: [Int]; let is_day: [Int] }
        let current: Current
        let daily: Daily
        let hourly: Hourly
    }

    static func geocode(_ city: String) async throws -> (lat: Double, lon: Double) {
        let p = try await place(city)
        return (p.latitude, p.longitude)
    }

    private static func place(_ city: String) async throws -> Geo.R {
        var g = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        g.queryItems = [.init(name: "name", value: city), .init(name: "count", value: "1"),
                        .init(name: "language", value: "de"), .init(name: "format", value: "json")]
        let (gd, _) = try await URLSession.shared.data(from: g.url!)
        guard let place = try JSONDecoder().decode(Geo.self, from: gd).results?.first else { throw URLError(.cannotFindHost) }
        return place
    }

    static func fetch(city: String) async throws -> WeatherSnapshot {
        let place = try await place(city)

        var f = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        f.queryItems = [
            .init(name: "latitude", value: String(place.latitude)),
            .init(name: "longitude", value: String(place.longitude)),
            .init(name: "current", value: "temperature_2m,weather_code,is_day"),
            .init(name: "daily", value: "temperature_2m_max,temperature_2m_min"),
            .init(name: "hourly", value: "temperature_2m,weather_code,is_day"),
            .init(name: "timeformat", value: "unixtime"),
            .init(name: "forecast_days", value: "2"),
            .init(name: "timezone", value: "auto"),
        ]
        let (fd, _) = try await URLSession.shared.data(from: f.url!)
        let fc = try JSONDecoder().decode(Forecast.self, from: fd)
        let now = Date()
        var hours: [WeatherSnapshot.Hour] = []
        for (i, t) in fc.hourly.time.enumerated() where Date(timeIntervalSince1970: t) > now && hours.count < 5 {
            hours.append(.init(date: Date(timeIntervalSince1970: t), temp: fc.hourly.temperature_2m[i],
                               code: fc.hourly.weather_code[i], isDay: fc.hourly.is_day[i] == 1))
        }
        return WeatherSnapshot(city: place.name, temp: fc.current.temperature_2m, code: fc.current.weather_code,
                               isDay: fc.current.is_day == 1,
                               high: fc.daily.temperature_2m_max.first ?? fc.current.temperature_2m,
                               low: fc.daily.temperature_2m_min.first ?? fc.current.temperature_2m,
                               hours: hours)
    }
}

// MARK: - Beispieldaten für die Vorschau in der App

enum Sample {
    static var events: [EventItem] {
        let base = Calendar.current.startOfDay(for: .now)
        return [
            EventItem(id: "1", title: L("Design-Review"), start: base.addingTimeInterval(14 * 3600), end: base.addingTimeInterval(15 * 3600), allDay: false),
            EventItem(id: "2", title: L("Laufen gehen"), start: base.addingTimeInterval(18.5 * 3600), end: base.addingTimeInterval(19.25 * 3600), allDay: false),
            EventItem(id: "3", title: L("Abendessen"), start: base.addingTimeInterval(20 * 3600), end: base.addingTimeInterval(22 * 3600), allDay: false),
        ]
    }
    /// Termine relativ zu jetzt – für die Abfahrtstafel in der Vorschau.
    static var departures: [EventItem] {
        let now = Date()
        let items: [(Double, Double, String)] = [(-0.1, 0.5, "Stand-up"), (0.4, 1.4, "Design-Review · Raum 3"), (1.5, 2, "Kita abholen"),
                                                 (3, 4, "Laufen · Park"), (4.5, 6, "Abendessen · Küche"), (6.5, 8, "Serie · Sofa"),
                                                 (8.5, 9, "Müll rausbringen"), (10, 11, "Schlafen")]
        return items.enumerated().map { i, e in
            let start = Calendar.current.date(bySetting: .second, value: 0, of: now.addingTimeInterval(e.0 * 3600)) ?? now
            return EventItem(id: "d\(i)", title: L(e.2), start: start, end: now.addingTimeInterval(e.1 * 3600), allDay: false)
        }
    }
    static let reminders = [
        ReminderItem(id: "a", title: L("Pakete zur Post"), done: false),
        ReminderItem(id: "b", title: L("Zahnarzt anrufen"), done: false),
        ReminderItem(id: "c", title: L("Winterreifen"), done: false),
        ReminderItem(id: "d", title: L("Geschenk besorgen"), done: false),
        ReminderItem(id: "e", title: L("Steuer abgeben"), done: false),
    ]
}
