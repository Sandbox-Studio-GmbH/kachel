import SwiftUI
import WidgetKit

// MARK: - Tall Clock

struct TallClockView: View {
    let date: Date
    let theme: Theme
    let family: WidgetFamily

    private func digits(_ s: String, _ size: CGFloat) -> some View {
        Text(s)
            .font(theme.clock(size))
            .foregroundStyle(theme.fg)
            .lineLimit(1)
            .minimumScaleFactor(0.3)
            .contentTransition(.numericText())
            .tightLine(size * (theme.usesDotFont ? 0.62 : 0.74))
    }

    var body: some View {
        switch family {
        case .systemSmall:
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: theme.usesDotFont ? 6 : 14) {
                    digits(TimeText.hh(date), 80)
                    digits(TimeText.mm(date), 80)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing) {
                    Cap(TimeText.dayShort(date), theme.acc)
                    Spacer()
                    Cap(TimeText.numericDate(date), theme.dim)
                }
            }
            .padding(16)

        case .systemMedium:
            HStack(spacing: 10) {
                HStack(spacing: 10) {
                    digits(TimeText.hh(date), 150)
                    digits(TimeText.mm(date), 150)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 4) {
                    Text(TimeText.dayName(date).uppercased())
                        .font(theme.display(24)).foregroundStyle(theme.fg)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text(TimeText.longDate(date)).font(theme.ui(13)).foregroundStyle(theme.dim)
                    Spacer()
                    Rectangle().fill(theme.dim.opacity(0.5)).frame(height: 1)
                    Cap(TimeText.weekLabel(date), theme.acc)
                }
                .frame(maxWidth: 110)
            }
            .padding(18)

        case .systemExtraLarge:
            HStack(alignment: .center, spacing: 28) {
                HStack(spacing: 18) {
                    digits(TimeText.hh(date), 300)
                    digits(TimeText.mm(date), 300)
                }
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 8) {
                    Cap(TimeText.monthName(date), theme.fg, size: 13)
                    CalendarGrid(date: date, theme: theme, size: 12, bold: true)
                    HStack {
                        Cap(TimeText.dayName(date), theme.acc, size: 12)
                        Spacer()
                        Text(TimeText.weekLabel(date)).font(theme.clock(34)).foregroundStyle(theme.fg).tightLine(28)
                    }
                }
                .frame(width: 230)
            }
            .padding(26)

        default: // groß + extragroß hoch: Hero mit Kalender
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    digits(TimeText.hh(date), 230)
                    digits(TimeText.mm(date), 230)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                HStack(alignment: .bottom, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Cap(TimeText.monthName(date), theme.fg)
                        CalendarGrid(date: date, theme: theme, size: 10, bold: true)
                    }
                    .frame(width: 176)
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 2) {
                        Cap(TimeText.dayName(date), theme.acc)
                        Text(TimeText.weekLabel(date)).font(theme.clock(40)).foregroundStyle(theme.fg)
                    }
                }
            }
            .padding(20)
        }
    }
}

// MARK: - Flip

struct FlipClockView: View {
    let date: Date
    let theme: Theme
    let family: WidgetFamily

    private func cards(_ size: CGFloat, gap: CGFloat, radius: CGFloat) -> some View {
        HStack(spacing: gap) {
            FlipCard(text: TimeText.hh(date), theme: theme, size: size, radius: radius)
            FlipCard(text: TimeText.mm(date), theme: theme, size: size, radius: radius)
        }
    }

    var body: some View {
        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 8) {
                Cap(TimeText.compactDate(date), theme.fg, size: 10)
                cards(54, gap: 6, radius: 10)
            }
            .padding(14)
        case .systemMedium:
            VStack(spacing: 8) {
                HStack {
                    Cap(TimeText.compactDate(date), theme.fg)
                    Spacer()
                    Cap(TimeText.weekLabel(date), theme.acc)
                }
                cards(92, gap: 10, radius: 12)
            }
            .padding(14)
        default:
            let xl = family == .systemExtraLarge
            VStack(spacing: 12) {
                cards(xl ? 210 : 150, gap: xl ? 18 : 12, radius: xl ? 26 : 20)
                HStack {
                    Cap(TimeText.dayName(date), theme.fg, size: xl ? 14 : 12)
                    Spacer()
                    Cap("\(TimeText.longDate(date)) · \(TimeText.weekLabel(date))", theme.acc, size: xl ? 14 : 12)
                }
            }
            .padding(xl ? 24 : 18)
        }
    }
}

// MARK: - Dot Matrix

struct DotMatrixView: View {
    let date: Date
    let theme: Theme
    let family: WidgetFamily

    private func time(_ size: CGFloat) -> some View {
        HStack(spacing: size * 0.1) {
            Text(TimeText.hh(date))
            VStack(spacing: size * 0.2) {
                Rectangle().frame(width: size * 0.11, height: size * 0.11)
                Rectangle().frame(width: size * 0.11, height: size * 0.11)
            }
            .foregroundStyle(theme.acc)
            .offset(y: -size * 0.04)
            Text(TimeText.mm(date))
        }
        .font(KFont.dot(size))
        .foregroundStyle(theme.fg)
        .lineLimit(1)
        .minimumScaleFactor(0.4)
        .contentTransition(.numericText())
    }

    private func dateLine(_ size: CGFloat) -> some View {
        Text(TimeText.compactDate(date)).font(KFont.dot(size)).foregroundStyle(theme.dim).lineLimit(1)
    }

    var body: some View {
        let m = TimeText.minute(date)
        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 4) {
                time(44)
                dateLine(13)
                Spacer(minLength: 4)
                MinuteDots(minute: m, theme: theme, columns: 12, spacing: 3.5)
            }
            .padding(15)
        case .systemMedium:
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    time(64)
                    dateLine(17)
                }
                MinuteDots(minute: m, theme: theme, columns: 12, spacing: 4)
                    .frame(width: 128)
            }
            .padding(18)
        default:
            VStack(alignment: .leading, spacing: 8) {
                time(family == .systemExtraLarge ? 150 : 100)
                dateLine(family == .systemExtraLarge ? 30 : 22)
                Spacer(minLength: 8)
                MinuteDots(minute: m, theme: theme, columns: family == .systemExtraLarge ? 30 : 12,
                           spacing: family == .systemExtraLarge ? 7 : 6)
            }
            .padding(22)
        }
    }
}

// MARK: - Wortuhr

struct WordClockView: View {
    let date: Date
    let theme: Theme
    let family: WidgetFamily

    private func phrase(_ size: CGFloat) -> some View {
        let w = TimeText.words(date)
        return (Text(w.lead).font(theme.serif(size))
            + Text(w.hour).font(theme.serif(size, italic: true)).foregroundStyle(theme.acc)
            + Text(w.tail).font(theme.serif(size)))
            .foregroundStyle(theme.fg)
            .lineLimit(4)
            .minimumScaleFactor(0.5)
            .lineSpacing(-size * 0.08)
            .contentTransition(.numericText())
    }

    var body: some View {
        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 6) {
                Cap("Es ist", theme.dim, size: 10)
                phrase(27)
                Spacer(minLength: 0)
                Cap(TimeText.time(date), theme.acc, size: 10)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(15)
        case .systemMedium:
            VStack(alignment: .leading, spacing: 6) {
                Cap("Es ist", theme.dim)
                phrase(38)
                Spacer(minLength: 0)
                HStack {
                    Cap("\(TimeText.dayName(date)), \(TimeText.longDate(date))", theme.fg)
                    Spacer()
                    Cap(TimeText.time(date), theme.acc)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        default:
            let xl = family == .systemExtraLarge
            VStack(alignment: .leading, spacing: 10) {
                Cap("Es ist", theme.dim, size: xl ? 14 : 11)
                phrase(xl ? 76 : 56)
                Spacer(minLength: 0)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(TimeText.dayName(date).uppercased()).font(theme.display(xl ? 30 : 24)).foregroundStyle(theme.fg)
                        Text(TimeText.longDate(date)).font(theme.ui(xl ? 15 : 13)).foregroundStyle(theme.dim)
                    }
                    Spacer()
                    Cap(TimeText.time(date), theme.acc, size: xl ? 14 : 11)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(xl ? 26 : 20)
        }
    }
}

// MARK: - Bauhaus Analog

struct AnalogFace: View {
    let date: Date
    let theme: Theme
    var showFace = true

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            let h = Double(TimeText.hour(date) % 12) + Double(TimeText.minute(date)) / 60
            let m = Double(TimeText.minute(date))
            ZStack {
                if showFace { Circle().fill(theme.panel) }
                ForEach(0..<12, id: \.self) { i in
                    Capsule()
                        .fill(theme.fg.opacity(i % 3 == 0 ? 0.9 : 0.35))
                        .frame(width: s * 0.03, height: s * (i % 3 == 0 ? 0.08 : 0.04))
                        .offset(y: -s * (i % 3 == 0 ? 0.41 : 0.43))
                        .rotationEffect(.degrees(Double(i) * 30))
                }
                Capsule()
                    .fill(theme.acc)
                    .frame(width: s * 0.1, height: s * 0.34)
                    .offset(y: -s * 0.12)
                    .rotationEffect(.degrees(h * 30))
                Capsule()
                    .fill(theme.fg)
                    .frame(width: s * 0.03, height: s * 0.46)
                    .offset(y: -s * 0.19)
                    .rotationEffect(.degrees(m * 6))
                Circle().fill(theme.acc2).frame(width: s * 0.12, height: s * 0.12)
            }
            .frame(width: s, height: s)
            .position(x: g.size.width / 2, y: g.size.height / 2)
        }
    }
}

struct AnalogClockView: View {
    let date: Date
    let theme: Theme
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                AnalogFace(date: date, theme: Theme(.aurora), showFace: false).padding(4)
            }
        case .systemSmall:
            AnalogFace(date: date, theme: theme).padding(12)
        default:
            VStack(spacing: 12) {
                AnalogFace(date: date, theme: theme)
                HStack {
                    Cap(TimeText.dayName(date), theme.fg)
                    Spacer()
                    Cap(TimeText.time(date), theme.acc)
                }
            }
            .padding(20)
        }
    }
}
