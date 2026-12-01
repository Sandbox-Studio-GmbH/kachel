import SwiftUI
import WidgetKit

// MARK: - Kalender

struct CalendarWidgetView: View {
    let date: Date
    let theme: Theme
    let family: WidgetFamily
    let events: [EventItem]
    let authorized: Bool

    private func eventList(_ limit: Int, size: CGFloat = 12.5) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Cap("Heute & morgen", theme.dim, size: 10)
            if !authorized {
                Text("Kalenderzugriff in der Kachel-App erlauben")
                    .font(theme.ui(size - 1)).foregroundStyle(theme.dim)
            } else if events.isEmpty {
                Text("Keine Termine").font(theme.ui(size, bold: true)).foregroundStyle(theme.dim)
            } else {
                ForEach(Array(events.prefix(limit).enumerated()), id: \.element.id) { i, e in
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 1.5).fill(i == 1 ? theme.acc2 : theme.acc).frame(width: 3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.title).font(theme.ui(size, bold: true)).foregroundStyle(theme.fg).lineLimit(1)
                            Text(e.timeLabel).font(KFont.mono(size * 0.8, bold: false)).foregroundStyle(theme.dim).lineLimit(1)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
    }

    var body: some View {
        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Cap(TimeText.monthName(date), theme.acc)
                    Spacer()
                    Cap(TimeText.dayShort(date), theme.dim)
                }
                CalendarGrid(date: date, theme: theme, size: 9.5)
                Spacer(minLength: 0)
            }
            .padding(13)
        case .systemMedium:
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Cap(TimeText.monthName(date), theme.acc)
                    CalendarGrid(date: date, theme: theme, size: 9)
                }
                .frame(width: 146)
                eventList(3)
            }
            .padding(14)
        default:
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    Text("\(TimeText.dayOfMonth(date))")
                        .font(theme.display(58)).foregroundStyle(theme.fg)
                        .tightLine(48)
                    VStack(alignment: .leading, spacing: 3) {
                        Cap(TimeText.dayName(date), theme.acc, size: 12)
                        Cap("\(TimeText.monthName(date)) \(String(Calendar.current.component(.year, from: date)))", theme.dim, size: 11)
                    }
                    Spacer()
                }
                CalendarGrid(date: date, theme: theme, size: 11.5)
                Rectangle().fill(theme.dim.opacity(0.3)).frame(height: 1)
                eventList(family == .systemLarge ? 3 : 6, size: 13)
            }
            .padding(18)
        }
    }
}

// MARK: - Wetter

struct WeatherWidgetView: View {
    let theme: Theme
    let family: WidgetFamily
    let weather: WeatherSnapshot?

    private func symbol(_ name: String, _ size: CGFloat) -> some View {
        Group {
            if theme.usesDotFont {
                Image(systemName: name).symbolRenderingMode(.monochrome).foregroundStyle(theme.acc)
            } else if theme.isDark {
                Image(systemName: name).symbolRenderingMode(.multicolor)
            } else {
                Image(systemName: name).symbolRenderingMode(.palette).foregroundStyle(theme.fg.opacity(0.75), Color(hex: 0xF3A712), theme.acc2)
            }
        }
        .font(.system(size: size))
    }

    private var main: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 2) {
                Cap(weather?.city ?? L("Wetter"), theme.fg)
                Spacer(minLength: 0)
                Text(weather.map { "\(Int($0.temp.rounded()))°" } ?? "–°")
                    .font(theme.clock(66)).foregroundStyle(theme.fg)
                    .tightLine(50)
                    .contentTransition(.numericText())
                Text(weather?.condition ?? L("Keine Daten"))
                    .font(theme.ui(12, bold: true)).foregroundStyle(theme.fg).lineLimit(1)
                Text(weather.map { String(localized: "H \(Int($0.high.rounded()))° · T \(Int($0.low.rounded()))°") } ?? L("Offline"))
                    .font(theme.ui(11)).foregroundStyle(theme.dim)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            symbol(weather?.symbol ?? "cloud", 34)
        }
    }

    var body: some View {
        switch family {
        case .systemSmall:
            main.padding(15)
        default:
            HStack(spacing: 14) {
                main.frame(width: 120)
                HStack(spacing: 0) {
                    ForEach(weather?.hours ?? [], id: \.self) { h in
                        VStack(spacing: 8) {
                            Text(String(format: "%02d", Calendar.current.component(.hour, from: h.date)))
                                .font(KFont.mono(10, bold: false)).foregroundStyle(theme.dim)
                            symbol(WeatherCode.symbol(h.code, isDay: h.isDay), 18).frame(height: 22)
                            Text("\(Int(h.temp.rounded()))°").font(theme.ui(13, bold: true)).foregroundStyle(theme.fg)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 10)
                .background(theme.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(15)
        }
    }
}

// MARK: - Erinnerungen

struct RemindersWidgetView: View {
    let theme: Theme
    let family: WidgetFamily
    let items: [ReminderItem]
    let total: Int
    let authorized: Bool
    /// Macht eine Zeile antippbar (im Widget: Button mit App Intent). `nil` = statisch.
    var rowAction: ((ReminderItem, AnyView) -> AnyView)? = nil

    private var limit: Int {
        switch family {
        case .systemSmall, .systemMedium: 4
        case .systemLarge: 9
        default: 12
        }
    }

    @ViewBuilder private func row(_ item: ReminderItem, size: CGFloat) -> some View {
        let label = HStack(spacing: 8) {
            Circle().strokeBorder(theme.dim, lineWidth: 1.6).frame(width: size * 1.25, height: size * 1.25)
            Text(item.title).font(theme.ui(size)).foregroundStyle(theme.fg).lineLimit(1)
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        if let rowAction {
            rowAction(item, AnyView(label))
        } else {
            label
        }
    }

    var body: some View {
        let size: CGFloat = family == .systemSmall ? 12 : 14
        VStack(alignment: .leading, spacing: family == .systemSmall ? 7 : 9) {
            HStack(alignment: .firstTextBaseline) {
                Text("Erinnerungen").font(theme.ui(size + 2, bold: true)).foregroundStyle(theme.acc).lineLimit(1)
                Spacer()
                Text("\(total)").font(theme.display(26)).foregroundStyle(theme.fg)
            }
            if !authorized {
                Text("Zugriff in der Kachel-App erlauben").font(theme.ui(size - 1)).foregroundStyle(theme.dim)
            } else if items.isEmpty {
                Text("Alles erledigt ✓").font(theme.ui(size, bold: true)).foregroundStyle(theme.dim)
            } else {
                ForEach(items.prefix(limit)) { row($0, size: size) }
            }
            Spacer(minLength: 0)
        }
        .padding(15)
    }
}

// MARK: - Fortschritt

struct DayProgressView: View {
    let date: Date
    let theme: Theme
    let family: WidgetFamily

    var body: some View {
        let p = TimeText.progress(date)
        switch family {
        case .accessoryCircular:
            Gauge(value: p.day) { Text("Tag") } currentValueLabel: { Text("\(Int(p.day * 100))") }
                .gaugeStyle(.accessoryCircularCapacity)
        case .accessoryInline:
            Text(Image(systemName: "chart.bar.fill")) + Text(" " + String(localized: "Tag \(Int(p.day * 100))% · Jahr \(Int(p.year * 100))%"))
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                ForEach([("Tag", p.day), ("Woche", p.week), ("Jahr", p.year)], id: \.0) { l, v in
                    HStack(spacing: 6) {
                        Text(L(l)).font(.system(size: 12, weight: .semibold)).frame(width: 44, alignment: .leading)
                        Gauge(value: v) { EmptyView() }.gaugeStyle(.accessoryLinearCapacity)
                        Text("\(Int(v * 100))%").font(.system(size: 11, weight: .medium)).monospacedDigit()
                    }
                }
            }
        case .systemSmall:
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    Ring(value: p.day, theme: theme, lineWidth: 10).frame(width: 60, height: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(Int(p.day * 100))%").font(theme.display(28)).foregroundStyle(theme.fg)
                        Cap("vom Tag", theme.dim, size: 9)
                    }
                }
                Spacer(minLength: 0)
                VStack(spacing: 5) {
                    BarRow(label: "Woche", value: p.week, theme: theme)
                    BarRow(label: "Monat", value: p.month, theme: theme)
                    BarRow(label: "Jahr", value: p.year, theme: theme)
                }
            }
            .padding(15)
        default:
            HStack(spacing: 8) {
                ForEach([("Tag", p.day), ("Woche", p.week), ("Monat", p.month), ("Jahr", p.year)], id: \.0) { l, v in
                    VStack(spacing: 8) {
                        ZStack {
                            Ring(value: v, theme: theme, lineWidth: 9)
                            Text("\(Int(v * 100))").font(theme.display(22)).foregroundStyle(theme.fg)
                        }
                        .frame(width: 66, height: 66)
                        Cap(l, theme.dim, size: 10)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
    }
}
