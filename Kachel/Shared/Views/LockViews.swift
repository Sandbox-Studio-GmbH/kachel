import SwiftUI
import WidgetKit

/// Widgets für den Sperrbildschirm (rund, rechteckig, Textzeile).
enum LockKind: String, CaseIterable, Identifiable {
    case word, next, calendar, weather, moon, sun, countdown, reminders, world, dots, week
    var id: String { rawValue }
    var widgetKind: String { "KachelLock." + rawValue }

    var name: String {
        L(["word": "Wortuhr", "next": "Nächster Termin", "calendar": "Kalender", "weather": "Wetter", "moon": "Mond",
           "sun": "Sonne", "countdown": "Countdown", "reminders": "Erinnerungen", "world": "Weltzeit",
           "dots": "Dot Matrix", "week": "Kalenderwoche"][rawValue]!)
    }

    var info: String {
        L(["word": "Die Uhrzeit in Worten", "next": "Dein nächster Termin mit Countdown", "calendar": "Tag, Wochentag und Woche",
           "weather": "Temperatur und Zustand", "moon": "Aktuelle Mondphase", "sun": "Tageslicht und Sonnenuntergang",
           "countdown": "Tage bis zu deinem Ereignis", "reminders": "Offene Erinnerungen", "world": "Uhrzeit in anderen Städten",
           "dots": "LED-Punkte für die Minuten der Stunde", "week": "Kalenderwoche auf einen Blick"][rawValue]!)
    }

    var families: [WidgetFamily] {
        switch self {
        case .word, .world: [.accessoryRectangular, .accessoryInline]
        case .dots: [.accessoryRectangular]
        case .week: [.accessoryCircular, .accessoryInline]
        case .calendar, .reminders: [.accessoryCircular, .accessoryRectangular]
        default: [.accessoryCircular, .accessoryRectangular, .accessoryInline]
        }
    }
}

struct LockData {
    var ctx = VariantContext()
    var weather: WeatherSnapshot?
    var reminders: [ReminderItem] = []
    var remindersTotal = 0
    var remindersAuthorized = true

    static var sample: LockData {
        LockData(ctx: .sample, weather: .sample, reminders: Sample.reminders, remindersTotal: Sample.reminders.count)
    }
}

private let hmFormat: DateFormatter = { let f = DateFormatter(); f.dateFormat = TimeText.uses24h ? "HH:mm" : "h:mm"; return f }()

struct LockView: View {
    let kind: LockKind
    let date: Date
    let family: WidgetFamily
    let data: LockData

    var body: some View {
        switch kind {
        case .word: word
        case .next: next
        case .calendar: calendar
        case .weather: weather
        case .moon: moon
        case .sun: sun
        case .countdown: countdown
        case .reminders: reminders
        case .world: world
        case .dots: dots
        case .week: week
        }
    }

    private var isInline: Bool { family == .accessoryInline }
    private var isCircular: Bool { family == .accessoryCircular }

    private func caption(_ s: String) -> some View {
        Text(s.uppercased()).font(.system(size: 11, weight: .semibold)).tracking(0.6).foregroundStyle(.secondary).lineLimit(1)
    }

    // MARK: Wortuhr
    private var word: some View {
        let w = TimeText.words(date)
        return Group {
            if isInline {
                Text("\(w.lead)\(w.hour)\(w.tail)".replacingOccurrences(of: ".", with: ""))
            } else {
                VStack(alignment: .leading, spacing: 1) {
                    caption(L("Es ist"))
                    (Text(w.lead) + Text(w.hour).italic().foregroundStyle(.primary) + Text(w.tail))
                        .font(KFont.serif(19)).lineLimit(2).minimumScaleFactor(0.7)
                        .widgetAccentable()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: Nächster Termin
    private var nextEvent: EventItem? { data.ctx.events.first { $0.end > date } }

    private var next: some View {
        let e = nextEvent
        let mins = e.map { max(0, Int($0.start.timeIntervalSince(date) / 60)) } ?? 0
        let rel = mins == 0 ? L("Jetzt") : (mins >= 60 ? String(localized: "in \(mins / 60) h") : String(localized: "in \(mins) min"))
        return Group {
            if isInline {
                if let e { Text(Image(systemName: "calendar")) + Text(" \(e.allDay ? L("ganzt.") : hmFormat.string(from: e.start)) \(e.title)") }
                else { Text(Image(systemName: "calendar")) + Text(" " + L("Keine Termine")) }
            } else if isCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: -1) {
                        Image(systemName: "calendar").font(.system(size: 11, weight: .semibold))
                        if e != nil && mins == 0 {
                            Text(L("Jetzt")).font(.system(size: 13, weight: .bold)).widgetAccentable()
                        } else {
                            Text(e == nil ? "–" : (mins >= 60 ? "\(mins / 60)" : "\(mins)")).font(KFont.tallBold(24)).widgetAccentable()
                            Text(e == nil ? "" : (mins >= 60 ? "h" : "min")).font(.system(size: 9, weight: .semibold))
                        }
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 1) {
                    caption(L("Nächster Termin"))
                    if let e {
                        Text(e.title).font(.system(size: 16, weight: .bold)).lineLimit(1).widgetAccentable()
                        Text("\(e.allDay ? L("Ganztägig") : hmFormat.string(from: e.start)) · \(rel)").font(.system(size: 13)).lineLimit(1)
                    } else {
                        Text(data.ctx.eventsAuthorized ? L("Keine Termine") : L("Zugriff in der Kachel-App erlauben"))
                            .font(.system(size: 13)).lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: Kalender
    private var calendar: some View {
        Group {
            if isCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: -2) {
                        Text(TimeText.dayShort(date)).font(.system(size: 11, weight: .bold)).widgetAccentable()
                        Text("\(TimeText.dayOfMonth(date))").font(KFont.tallBold(30))
                    }
                }
            } else {
                let cal = Calendar.current
                let start = cal.dateInterval(of: .weekOfYear, for: date)?.start ?? date
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        caption(TimeText.monthName(date))
                        Spacer()
                        caption(TimeText.weekLabel(date))
                    }
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { i in
                            let d = cal.date(byAdding: .day, value: i, to: start) ?? date
                            let isToday = cal.isDate(d, inSameDayAs: date)
                            VStack(spacing: 1) {
                                Text(String(TimeText.weekdayShort(cal.component(.weekday, from: d)).prefix(2))).font(.system(size: 9, weight: .semibold)).foregroundStyle(.secondary)
                                ZStack {
                                    if isToday { Circle().fill(.primary).widgetAccentable() }
                                    Text("\(TimeText.dayOfMonth(d))").font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(isToday ? Color.black : Color.primary)
                                        .blendMode(isToday ? .destinationOut : .normal)
                                }
                                .frame(width: 20, height: 20)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .compositingGroup()
                }
            }
        }
    }

    // MARK: Wetter
    private var weather: some View {
        let w = data.weather
        let temp = w.map { "\(Int($0.temp.rounded()))°" } ?? "–°"
        return Group {
            if isInline {
                Text(Image(systemName: w?.symbol ?? "cloud")) + Text(" \(temp) \(w?.city ?? "")")
            } else if isCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: w?.symbol ?? "cloud").font(.system(size: 16)).symbolRenderingMode(.hierarchical)
                        Text(temp).font(KFont.tallBold(22)).widgetAccentable()
                    }
                }
            } else {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        caption(w?.city ?? L("Wetter"))
                        Text(temp).font(KFont.tall(34)).widgetAccentable().tightLine(28)
                        Text(w.map { String(localized: "H \(Int($0.high.rounded()))° · T \(Int($0.low.rounded()))°") } ?? L("Offline"))
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: w?.symbol ?? "cloud").font(.system(size: 30)).symbolRenderingMode(.hierarchical)
                }
            }
        }
    }

    // MARK: Mond
    private var moonSymbol: String {
        ["moonphase.new.moon", "moonphase.waxing.crescent", "moonphase.first.quarter", "moonphase.waxing.gibbous",
         "moonphase.full.moon", "moonphase.waning.gibbous", "moonphase.last.quarter", "moonphase.waning.crescent"][Int((Astro.moonPhase(date) * 8).rounded()) % 8]
    }

    private var moon: some View {
        let ph = Astro.moonPhase(date)
        let ill = Int(Astro.moonIllumination(ph) * 100)
        return Group {
            if isInline {
                Text(Image(systemName: moonSymbol)) + Text(" \(Astro.moonName(ph))")
            } else if isCircular {
                ZStack {
                    Circle().fill(.primary.opacity(0.2))
                    MoonShape(phase: ph).fill(.primary).widgetAccentable()
                }
                .padding(4)
            } else {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(.primary.opacity(0.2))
                        MoonShape(phase: ph).fill(.primary).widgetAccentable()
                    }
                    .frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Astro.moonName(ph)).font(KFont.serif(18, italic: true)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(String(localized: "\(ill)% beleuchtet")).font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    // MARK: Sonne
    private var sun: some View {
        let s = data.ctx.sun ?? Astro.sunTimes(lat: Astro.berlin.lat, lon: Astro.berlin.lon, on: date)
        let rise = s?.rise ?? date, set = s?.set ?? date
        let isDay = date >= rise && date <= set
        let t = min(1, max(0, date.timeIntervalSince(rise) / max(1, set.timeIntervalSince(rise))))
        let left = set.timeIntervalSince(date)
        return Group {
            if isInline {
                Text(Image(systemName: isDay ? "sunset.fill" : "sunrise.fill")) + Text(" \(hmFormat.string(from: isDay ? set : rise))")
            } else if isCircular {
                Gauge(value: isDay ? t : 0) {
                    Image(systemName: isDay ? "sun.max.fill" : "moon.fill")
                } currentValueLabel: {
                    Text(hmFormat.string(from: isDay ? set : rise)).font(.system(size: 11, weight: .semibold))
                }
                .gaugeStyle(.accessoryCircular)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        caption(isDay ? String(localized: "Noch \(Int(left / 3600)) h \(Int(left.truncatingRemainder(dividingBy: 3600) / 60)) min") : L("Nacht"))
                        Spacer()
                    }
                    GeometryReader { g in
                        let w = g.size.width, h = g.size.height
                        let pt: (Double) -> CGPoint = { tt in
                            let th = Double.pi * (1 - tt)
                            return CGPoint(x: w / 2 + (w / 2 - 6) * cos(th), y: h - (h - 6) * sin(th))
                        }
                        ZStack(alignment: .topLeading) {
                            Path { p in for k in 0...40 { let q = pt(Double(k) / 40); k == 0 ? p.move(to: q) : p.addLine(to: q) } }
                                .stroke(.secondary, style: StrokeStyle(lineWidth: 1.2, dash: [2, 3]))
                            if isDay {
                                Path { p in for k in 0...40 { let q = pt(t * Double(k) / 40); k == 0 ? p.move(to: q) : p.addLine(to: q) } }
                                    .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round)).widgetAccentable()
                                Circle().fill(.primary).frame(width: 8, height: 8).position(pt(t)).widgetAccentable()
                            }
                        }
                    }
                    HStack {
                        Text("↑ \(hmFormat.string(from: rise))"); Spacer(); Text("↓ \(hmFormat.string(from: set))")
                    }
                    .font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: Countdown
    private var countdown: some View {
        let cal = Calendar.current
        let days = max(0, cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: data.ctx.countdownDate)).day ?? 0)
        let title = data.ctx.countdownTitle
        let label = days == 1 ? String(localized: "Tag bis \(title)") : String(localized: "Tage bis \(title)")
        return Group {
            if isInline {
                Text(Image(systemName: "sparkles")) + Text(" \(days) \(label)")
            } else if isCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: -2) {
                        Text("\(days)").font(KFont.tallBold(28)).widgetAccentable()
                        Text(days == 1 ? L("Tag") : L("Tage")).font(.system(size: 9, weight: .semibold))
                    }
                }
            } else {
                HStack(alignment: .center, spacing: 8) {
                    Text("\(days)").font(KFont.tallBold(44)).widgetAccentable().tightLine(36)
                    Text(label).font(KFont.serif(16, italic: true)).lineLimit(2).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                }
            }
        }
    }

    // MARK: Erinnerungen
    private var reminders: some View {
        Group {
            if isCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: "checklist").font(.system(size: 13, weight: .semibold))
                        Text("\(data.remindersTotal)").font(KFont.tallBold(24)).widgetAccentable()
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        caption(L("Erinnerungen"))
                        Spacer()
                        Text("\(data.remindersTotal)").font(.system(size: 13, weight: .bold)).widgetAccentable()
                    }
                    if !data.remindersAuthorized {
                        Text(L("Zugriff in der Kachel-App erlauben")).font(.system(size: 12)).lineLimit(2)
                    } else if data.reminders.isEmpty {
                        Text(L("Alles erledigt ✓")).font(.system(size: 13, weight: .semibold))
                    } else {
                        ForEach(data.reminders.prefix(2)) { r in
                            HStack(spacing: 5) {
                                Circle().stroke(lineWidth: 1.3).frame(width: 9, height: 9)
                                Text(r.title).font(.system(size: 13)).lineLimit(1)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    // MARK: Weltzeit
    private func cityTime(_ tz: String) -> String {
        let f = DateFormatter()
        f.timeZone = TimeZone(identifier: tz)
        f.dateFormat = TimeText.uses24h ? "HH:mm" : "h:mm"
        return f.string(from: date)
    }

    private var world: some View {
        let cities = Array(WorldView.cities.dropFirst().prefix(3))
        return Group {
            if isInline {
                Text(Image(systemName: "globe")) + Text(" " + cities.prefix(2).map { "\(L($0.0)) \(cityTime($0.1))" }.joined(separator: " · "))
            } else {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(cities, id: \.0) { c in
                        HStack {
                            Text(L(c.0)).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                            Spacer()
                            Text(cityTime(c.1)).font(KFont.tall(19)).widgetAccentable()
                        }
                    }
                }
            }
        }
    }

    // MARK: Dot Matrix
    private var dots: some View {
        let m = TimeText.minute(date)
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(TimeText.hh(date)).font(KFont.dot(28)).widgetAccentable()
                Text(TimeText.mm(date)).font(KFont.dot(28))
            }
            VStack(spacing: 2.5) {
                ForEach(0..<5, id: \.self) { r in
                    HStack(spacing: 2.5) {
                        ForEach(0..<12, id: \.self) { c in
                            let i = r * 12 + c
                            Circle().fill(.primary).opacity(i <= m ? 1 : 0.22).aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
            .widgetAccentable()
        }
    }

    // MARK: Kalenderwoche
    private var week: some View {
        Group {
            if isInline {
                Text("\(TimeText.weekLabel(date)) · \(TimeText.dayName(date)), \(TimeText.longDate(date))")
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: -3) {
                        Text(TimeText.isGerman ? "KW" : "WK").font(.system(size: 11, weight: .bold))
                        Text("\(TimeText.isoWeek(date))").font(KFont.tallBold(30)).widgetAccentable()
                    }
                }
            }
        }
    }
}
