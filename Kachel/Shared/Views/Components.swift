import SwiftUI
import WidgetKit

/// Kleine Versal-Beschriftung in Mono.
struct Cap: View {
    let text: String
    var color: Color
    var size: CGFloat = 11

    init(_ text: String, _ color: Color, size: CGFloat = 11) {
        self.text = text
        self.color = color
        self.size = size
    }

    var body: some View {
        Text(L(text).uppercased())
            .font(KFont.mono(size))
            .tracking(size * 0.08)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

/// Monatsraster mit hervorgehobenem Heute.
struct CalendarGrid: View {
    @Environment(\.kachelClear) private var clear
    let date: Date
    let theme: Theme
    var size: CGFloat = 10
    var bold = false

    var body: some View {
        let today = TimeText.dayOfMonth(date)
        let weeks = TimeText.monthGrid(date)
        let cell = size * 1.8
        let font = theme.usesDotFont ? KFont.mono(size * 0.9) : (bold ? KFont.tallBold(size * 1.25) : KFont.ui(size, bold: true))
        VStack(spacing: size * 0.1) {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    Text(TimeText.weekdayHeader[i])
                        .font(font)
                        .foregroundStyle(theme.dim)
                        .frame(maxWidth: .infinity)
                        .frame(height: cell)
                }
            }
            ForEach(weeks.indices, id: \.self) { w in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { i in
                        let day = weeks[w][i]
                        ZStack {
                            if day == today {
                                if clear {
                                    Circle().stroke(lineWidth: 1.5).frame(width: cell * 0.95, height: cell * 0.95).widgetAccentable()
                                } else {
                                    Circle().fill(theme.acc).frame(width: cell * 0.95, height: cell * 0.95)
                                }
                            }
                            if let day {
                                Text("\(day)")
                                    .font(font)
                                    .foregroundStyle(day == today && !clear ? theme.onAcc : (TimeText.isWeekend(column: i) ? theme.acc : theme.fg))
                                    .opacity(day < today ? 0.38 : 1)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: cell)
                    }
                }
            }
        }
    }
}

/// Klappzahl-Karte.
struct FlipCard: View {
    @Environment(\.kachelClear) private var clear
    let text: String
    let theme: Theme
    let size: CGFloat
    var radius: CGFloat = 12

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(clear ? Color.white.opacity(0.14) : theme.card)
            VStack(spacing: 0) {
                Rectangle().fill(.white.opacity(0.045))
                Color.clear
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            GeometryReader { g in
                // Schriftgröße an die Karte anpassen (zwei Ziffern ≈ 1,25 em breit)
                let fs = min(size, (g.size.width - 8) / (theme.usesDotFont ? 1.3 : 1.25), g.size.height * 0.82)
                Text(text)
                    .font(theme.usesDotFont ? KFont.dot(fs * 0.82) : KFont.ui(fs, bold: true))
                    .tracking(theme.usesDotFont ? 0 : -fs * 0.04)
                    .foregroundStyle(theme.cardFg)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                    .frame(width: g.size.width, height: g.size.height)
            }
            Rectangle().fill(clear ? Color.clear : Color.black.opacity(0.45)).frame(height: max(1.5, size * 0.014))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 60 Punkte = Minuten der aktuellen Stunde.
struct MinuteDots: View {
    let minute: Int
    let theme: Theme
    var columns = 12
    var spacing: CGFloat = 4

    var body: some View {
        let rows = 60 / columns
        VStack(spacing: spacing) {
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: spacing) {
                    ForEach(0..<columns, id: \.self) { c in
                        let i = r * columns + c
                        Circle()
                            .fill(i < minute ? theme.acc : theme.fg)
                            .opacity(i < minute || i == minute ? 1 : 0.15)
                            .shadow(color: i == minute ? theme.acc : .clear, radius: 3)
                            .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
    }
}

struct Ring: View {
    let value: Double
    let theme: Theme
    var lineWidth: CGFloat = 8

    var body: some View {
        ZStack {
            Circle().stroke(theme.panel, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, value)))
                .stroke(theme.acc, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
        }
        .padding(lineWidth / 2)
    }
}

struct BarRow: View {
    let label: String
    let value: Double
    let theme: Theme
    var size: CGFloat = 9

    var body: some View {
        HStack(spacing: 6) {
            Cap(label, theme.fg, size: size).frame(width: size * 4.2, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.panel)
                    Capsule().fill(theme.fg).frame(width: max(size * 0.6, g.size.width * value))
                }
            }
            .frame(height: size * 0.6)
            Cap("\(Int(value * 100))%", theme.dim, size: size).frame(width: size * 3.2, alignment: .trailing)
        }
    }
}

/// Größe eines Widgets in Punkten (iPhone 6,1″) – für die Vorschau in der App.
enum WidgetSize {
    static func of(_ family: WidgetFamily) -> CGSize {
        switch family {
        case .systemSmall: CGSize(width: 158, height: 158)
        case .systemMedium: CGSize(width: 338, height: 158)
        case .systemLarge: CGSize(width: 338, height: 354)
        case .systemExtraLarge: CGSize(width: 715, height: 338)
        case .accessoryCircular: CGSize(width: 72, height: 72)
        case .accessoryRectangular: CGSize(width: 160, height: 72)
        case .accessoryInline: CGSize(width: 250, height: 22)
        default: CGSize(width: 334, height: 550)
        }
    }

    static func name(_ family: WidgetFamily) -> String {
        switch family {
        case .systemSmall: L("Klein")
        case .systemMedium: L("Mittel")
        case .systemLarge: L("Groß")
        case .systemExtraLarge: L("Extragroß")
        case .accessoryCircular: L("Sperrbildschirm rund")
        case .accessoryRectangular: L("Sperrbildschirm")
        case .accessoryInline: L("Textzeile")
        default: L("Extragroß hoch")
        }
    }
}

extension View {
    /// Text mit eigener Zeilenhöhe: nutzt die natürliche Texthöhe, belegt im Layout aber nur `height`.
    func tightLine(_ height: CGFloat) -> some View {
        fixedSize(horizontal: false, vertical: true)
            .frame(height: height)
    }
}
