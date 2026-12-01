import SwiftUI

// MARK: - Nixie

struct NixieTube: View {
    let digit: String
    let w: CGFloat
    let h: CGFloat
    let fs: CGFloat

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: w / 2, bottomLeadingRadius: 6, bottomTrailingRadius: 6, topTrailingRadius: w / 2)
        ZStack {
            shape.fill(LinearGradient(colors: [.white.opacity(0.08), .clear, .clear, .white.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
            shape.stroke(Color(hex: 0xFFDCB4).opacity(0.16), lineWidth: 1)
            ForEach(["8", "0"], id: \.self) { g in
                Text(g).font(KFont.tall(fs)).foregroundStyle(Color(hex: 0xC99C72).opacity(0.09)).fixedSize()
            }
            Text(digit)
                .font(KFont.tall(fs))
                .foregroundStyle(Color(hex: 0xFFC58A))
                .shadow(color: Color(hex: 0xFF8A2A), radius: 2)
                .shadow(color: Color(hex: 0xFF6A00), radius: 7)
                .shadow(color: Color(hex: 0xFF5A00).opacity(0.7), radius: 16)
                .fixedSize()
                .contentTransition(.numericText())
            Capsule().fill(LinearGradient(colors: [.white.opacity(0.2), .clear], startPoint: .top, endPoint: .bottom))
                .frame(width: w * 0.14, height: h * 0.55)
                .offset(x: -w * 0.28, y: -h * 0.12)
        }
        .frame(width: w, height: h)
        .clipShape(shape)
    }
}

struct NixieView: View {
    let date: Date
    let f: Fam
    private let label = Color(hex: 0xA8836A)

    var body: some View {
        let d = Array(TimeText.hh(date) + TimeText.mm(date)).map(String.init)
        let (w, h, fs): (CGFloat, CGFloat, CGFloat) = switch f {
        case .s: (30, 64, 54)
        case .m: (58, 104, 92)
        case .l: (64, 150, 128)
        case .xlp: (66, 170, 140)
        }
        let colon = VStack(spacing: h * 0.18) {
            ForEach(0..<2, id: \.self) { _ in
                Circle().fill(Color(hex: 0xFF8A2A)).frame(width: 5, height: 5).shadow(color: Color(hex: 0xFF6A00), radius: 4)
            }
        }
        VStack(spacing: 0) {
            if f == .xlp { Spacer(minLength: 0) }
            HStack(alignment: .bottom, spacing: f == .s ? 3 : 7) {
                NixieTube(digit: d[0], w: w, h: h, fs: fs)
                NixieTube(digit: d[1], w: w, h: h, fs: fs)
                if f != .s { colon.frame(height: h) }
                NixieTube(digit: d[2], w: w, h: h, fs: fs)
                NixieTube(digit: d[3], w: w, h: h, fs: fs)
            }
            .padding(.top, f == .s ? 22 : f == .m ? 14 : 34)
            if f == .l || f == .xlp {
                Spacer(minLength: 0)
                Text(verbatim: "\(TimeText.dayName(date)),\n\(TimeText.longDate(date))")
                    .font(KFont.serif(f == .xlp ? 32 : 26, italic: true))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(hex: 0xFFB070))
                    .shadow(color: Color(hex: 0xFF6A00).opacity(0.6), radius: 10)
            }
            Spacer(minLength: 0)
            HStack {
                capText("\(TimeText.dayShort(date)) \(TimeText.numericDate(date))", 10, label)
                Spacer()
                capText(TimeText.weekLabel(date), 10, label)
            }
            .padding(.horizontal, 15)
            .padding(.bottom, 12)
        }
    }
}

// MARK: - LCD (Siebensegment)

struct SevenSegShape: Shape {
    let segments: String

    func path(in r: CGRect) -> Path {
        // Raster 47 × 70 mit leichter Kursive
        let sx = r.width / 47, sy = r.height / 70
        func p(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: r.minX + (x + (70 - y) * 0.105) * sx, y: r.minY + y * sy)
        }
        func h(_ y: Double) -> [CGPoint] { [p(7, y), p(10, y - 3), p(30, y - 3), p(33, y), p(30, y + 3), p(10, y + 3)] }
        func v(_ x: Double, _ y1: Double, _ y2: Double) -> [CGPoint] {
            [p(x, y1), p(x + 3, y1 + 3), p(x + 3, y2 - 3), p(x, y2), p(x - 3, y2 - 3), p(x - 3, y1 + 3)]
        }
        let all: [Character: [CGPoint]] = [
            "a": h(4), "g": h(35), "d": h(66),
            "f": v(4, 7, 33), "b": v(36, 7, 33), "e": v(4, 37, 63), "c": v(36, 37, 63),
        ]
        var path = Path()
        for s in segments { if let pts = all[s] { path.addLines(pts); path.closeSubpath() } }
        return path
    }
}

struct SevenSegDigit: View {
    let n: Int
    private static let map = ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgedc", "abc", "abcdefg", "abfgcd"]
    var body: some View {
        ZStack {
            SevenSegShape(segments: "abcdefg").fill(Color(hex: 0x1B2116).opacity(0.07))
            SevenSegShape(segments: Self.map[n]).fill(Color(hex: 0x1B2116))
        }
        .aspectRatio(47.0 / 70.0, contentMode: .fit)
    }
}

struct LCDView: View {
    @Environment(\.kachelClear) private var clear
    let date: Date
    let f: Fam

    var body: some View {
        let d = Array(TimeText.hh(date) + TimeText.mm(date)).compactMap { Int(String($0)) }
        let ink = Color(hex: 0x1B2116)
        let today = Calendar.current.component(.weekday, from: date)
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(clear ? AnyShapeStyle(Color.white.opacity(0.12)) : AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xC6CFB3), Color(hex: 0xA6B190)], startPoint: .top, endPoint: .bottom)))
                .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(.black.opacity(0.25), lineWidth: 1.5))
                .softShadow(.black.opacity(0.35), radius: 3, y: 1)
            VStack(spacing: f == .s ? 6 : 8) {
                HStack {
                    ForEach(0..<7, id: \.self) { i in
                        let wd = TimeText.weekdayOrder[i]
                        Text(String(TimeText.weekdayShort(wd).prefix(2)))
                            .font(KFont.mono(f == .s ? 7.5 : 8.5)).foregroundStyle(ink.opacity(wd == today ? 1 : 0.18))
                        if i < 6 { Spacer(minLength: 0) }
                    }
                }
                HStack(spacing: f == .s ? 3 : 6) {
                    SevenSegDigit(n: d[0]); SevenSegDigit(n: d[1])
                    VStack(spacing: f == .s ? 8 : 14) {
                        Rectangle().fill(ink).frame(width: 5, height: 5)
                        Rectangle().fill(ink).frame(width: 5, height: 5)
                    }
                    SevenSegDigit(n: d[2]); SevenSegDigit(n: d[3])
                }
                .frame(maxHeight: .infinity)
                HStack {
                    Text("\(TimeText.numericDate(date)) · \(TimeText.weekLabel(date))")
                    Spacer()
                    if f != .s { Text("24H") }
                }
                .font(KFont.mono(f == .s ? 8 : 9)).foregroundStyle(ink)
            }
            .padding(.horizontal, f == .s ? 10 : 14)
            .padding(.vertical, 10)
        }
        .padding(12)
    }
}

// MARK: - Orbit (Kepler: innen schnell, außen langsam)

struct OrbitSystem: View {
    let date: Date

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            let c = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
            let minuteAngle = Double(TimeText.minute(date)) * 6 * .pi / 180
            let hourAngle = (Double(TimeText.hour(date) % 12) + Double(TimeText.minute(date)) / 60) * 30 * .pi / 180
            let rIn = s * 0.26, rOut = s * 0.41
            ZStack {
                ForEach(0..<36, id: \.self) { i in
                    let x = Double((i * 7919) % 997) / 997, y = Double((i * 104_729) % 991) / 991
                    Circle().fill(.white.opacity(0.15 + Double(i % 5) * 0.1))
                        .frame(width: 1 + CGFloat(i % 3) * 0.6, height: 1 + CGFloat(i % 3) * 0.6)
                        .position(x: x * g.size.width, y: y * g.size.height)
                }
                Circle().stroke(Color(hex: 0xB4BEFF).opacity(0.2), lineWidth: 0.8).frame(width: rIn * 2, height: rIn * 2).position(c)
                Circle().stroke(Color(hex: 0xB4BEFF).opacity(0.2), lineWidth: 0.8).frame(width: rOut * 2, height: rOut * 2).position(c)
                Circle().fill(Color(hex: 0xFFCF5A).opacity(0.2)).frame(width: s * 0.2, height: s * 0.2).position(c)
                Circle().fill(Color(hex: 0xFFD56B)).frame(width: s * 0.11, height: s * 0.11).position(c)
                    .shadow(color: Color(hex: 0xFFB43A), radius: 6)
                // Minuten: innen, klein, schnell
                Circle().fill(Color(hex: 0x7FD6FF)).frame(width: s * 0.05, height: s * 0.05)
                    .position(x: c.x + rIn * sin(minuteAngle), y: c.y - rIn * cos(minuteAngle))
                // Stunden: außen, groß, langsam – mit Ring
                let hp = CGPoint(x: c.x + rOut * sin(hourAngle), y: c.y - rOut * cos(hourAngle))
                Circle().stroke(Color(hex: 0xFF6F91).opacity(0.35), lineWidth: 0.8).frame(width: s * 0.16, height: s * 0.16).position(hp)
                Circle().fill(Color(hex: 0xFF6F91)).frame(width: s * 0.09, height: s * 0.09).position(hp)
            }
        }
    }
}

struct OrbitView: View {
    let date: Date
    let f: Fam
    private let label = Color(hex: 0xCFD6FF)

    var body: some View {
        switch f {
        case .s:
            OrbitSystem(date: date).padding(6)
        case .m:
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 8) {
                    bigText(TimeText.time(date), KFont.tall(58), size: 58)
                    capText("\(TimeText.dayShort(date)) \(TimeText.dayMonthShort(date))", 10, label)
                    Spacer(minLength: 0)
                    HStack(spacing: 10) {
                        legend(0x7FD6FF, "Min"); legend(0xFF6F91, "Std")
                    }
                }
                .padding(.vertical, 18)
                .padding(.leading, 18)
                OrbitSystem(date: date).frame(width: 158)
            }
        default:
            VStack(spacing: 0) {
                if f == .xlp {
                    bigText(TimeText.time(date), KFont.tall(96), size: 96).padding(.top, 26)
                }
                OrbitSystem(date: date).padding(8)
                capText("\(TimeText.time(date)) · \(TimeText.dayShort(date)) \(TimeText.dayMonthShort(date))", 12, label)
                    .padding(.bottom, 14)
            }
        }
    }

    private func legend(_ hex: UInt32, _ s: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(Color(hex: hex)).frame(width: 6, height: 6)
            capText(s, 9, label.opacity(0.7))
        }
    }
}

// MARK: - Poster

struct PosterView: View {
    @Environment(\.kachelClear) private var clear
    let date: Date
    let f: Fam
    private let ink = Color(hex: 0x111111)
    private let red = Color(hex: 0xE63B2E)

    private var grid: some View {
        GeometryReader { g in
            Path { p in
                for i in 1..<3 { let x = g.size.width * CGFloat(i) / 3; p.move(to: .init(x: x, y: 0)); p.addLine(to: .init(x: x, y: g.size.height)) }
                for i in 1..<4 { let y = g.size.height * CGFloat(i) / 4; p.move(to: .init(x: 0, y: y)); p.addLine(to: .init(x: g.size.width, y: y)) }
            }
            .stroke(.black.opacity(0.06), lineWidth: 1)
        }
    }

    private var vertical: some View {
        Text(verbatim: "\(TimeText.dayName(date)) \(TimeText.numericDateYear(date))")
            .font(KFont.mono(9.5)).tracking(1.6).foregroundStyle(ink)
            .fixedSize()
            .rotationEffect(.degrees(-90))
            .frame(width: 12)
    }

    var body: some View {
        let h = TimeText.hh(date), m = TimeText.mm(date)
        ZStack {
            grid
            if f == .m {
                Circle().fill(red.opacity(clear ? 0.28 : 1)).widgetAccentable().frame(width: 64, height: 64).position(x: 268, y: 16)
                HStack(alignment: .bottom, spacing: 0) {
                    Text(h).font(KFont.tallBold(138)).foregroundStyle(ink).fixedSize().tightLine(104)
                    OutlinedText(text: m, font: KFont.tallBold(138), color: ink, width: 1.6).tightLine(104)
                    Spacer(minLength: 0)
                    vertical.frame(height: 120)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
                .frame(maxHeight: .infinity, alignment: .bottom)
            } else {
                let size: CGFloat = f == .xlp ? 250 : 190
                GeometryReader { g in
                    Circle().fill(red.opacity(clear ? 0.28 : 1)).widgetAccentable().frame(width: f == .xlp ? 150 : 112, height: f == .xlp ? 150 : 112)
                        .position(x: g.size.width - 30, y: g.size.height * 0.42)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Spacer(minLength: 0)
                    Text(h).font(KFont.tallBold(size)).foregroundStyle(ink).fixedSize().tightLine(size * 0.74)
                    OutlinedText(text: m, font: KFont.tallBold(size), color: ink, width: 2).tightLine(size * 0.74)
                    HStack {
                        capText(TimeText.weekLabel(date), 10, ink)
                        Spacer()
                        capText("\(TimeText.monthShort(date)) \(Calendar.current.component(.year, from: date))", 10, red)
                    }
                    .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                VStack { vertical.frame(height: 160); Spacer() }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 14).padding(.top, 14)
            }
        }
    }
}

// MARK: - Binär

struct BinaryView: View {
    let date: Date

    var body: some View {
        let d = Array(TimeText.hh(date) + TimeText.mm(date)).compactMap { Int(String($0)) }
        let rows = [2, 4, 3, 4]
        let on = Color(hex: 0x5FD8FF), off = Color(hex: 0x9FE7FF).opacity(0.1)
        HStack(alignment: .bottom, spacing: 8) {
            VStack(spacing: 6) {
                ForEach([8, 4, 2, 1], id: \.self) { b in
                    Text("\(b)").font(KFont.mono(9)).foregroundStyle(Color(hex: 0x9FE7FF).opacity(0.4)).frame(height: 17)
                }
                Color.clear.frame(height: 14)
            }
            ForEach(0..<4, id: \.self) { i in
                VStack(spacing: 6) {
                    ForEach((0..<4).reversed(), id: \.self) { bit in
                        if bit < rows[i] {
                            RoundedRectangle(cornerRadius: 5).fill((d[i] >> bit) & 1 == 1 ? on : off)
                                .frame(width: 18, height: 17)
                                .shadow(color: (d[i] >> bit) & 1 == 1 ? on.opacity(0.6) : .clear, radius: 5)
                        } else {
                            Color.clear.frame(width: 18, height: 17)
                        }
                    }
                    Text("\(d[i])").font(KFont.mono(13)).foregroundStyle(Color(hex: 0x9FE7FF)).frame(height: 14)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(14)
    }
}

// MARK: - Himmel

struct SkyView: View {
    let date: Date
    let f: Fam

    var body: some View {
        let sun = Astro.sunTimes(lat: Astro.berlin.lat, lon: Astro.berlin.lon, on: date)
        let isDay = sun.map { date >= $0.rise && date <= $0.set } ?? (6...17).contains(TimeText.hour(date))
        let t = sun.map { min(1, max(0, date.timeIntervalSince($0.rise) / $0.set.timeIntervalSince($0.rise))) } ?? 0.5
        let size: CGFloat = f == .s ? 58 : f == .m ? 84 : 124
        GeometryReader { g in
            ZStack(alignment: .bottomLeading) {
                if isDay {
                    Circle().fill(Color(hex: 0xFFF3C4)).frame(width: 34, height: 34)
                        .shadow(color: Color(hex: 0xFFE6A0).opacity(0.7), radius: 18)
                        .position(x: g.size.width * (0.12 + t * 0.7), y: g.size.height * (0.72 - sin(.pi * t) * 0.55))
                } else {
                    Circle().fill(Color(hex: 0xE9ECFF)).frame(width: 22, height: 22)
                        .shadow(color: Color(hex: 0xDCE1FF).opacity(0.6), radius: 10)
                        .position(x: g.size.width * 0.8, y: g.size.height * 0.2)
                }
                VStack(alignment: .leading, spacing: 6) {
                    bigText(TimeText.time(date), KFont.tall(size), size: size)
                        .softShadow(.black.opacity(0.15), radius: 10, y: 2)
                    capText("\(TimeText.dayName(date)) · \(TimeText.longDate(date))", 10, .white.opacity(0.9))
                }
                .padding(16)
            }
        }
    }
}

// MARK: - Zählwerk

struct CounterView: View {
    @Environment(\.kachelClear) private var clear
    let date: Date

    private func roll(_ n: Int, max: Int) -> some View {
        let prev = (n + max) % (max + 1), next = (n + 1) % (max + 1)
        return (clear ? Color.white.opacity(0.14) : Color(hex: 0xF2EFE6))
            .overlay {
                VStack(spacing: 0) {
                    ForEach([prev, n, next], id: \.self) { v in
                        Text("\(v)").font(KFont.ui(64, bold: true)).foregroundStyle(Color(hex: 0x141414)).frame(height: 78)
                    }
                }
                .fixedSize()
                .contentTransition(.numericText())
            }
            .overlay {
                if !clear {
                    LinearGradient(stops: [.init(color: .black.opacity(0.65), location: 0), .init(color: .clear, location: 0.3),
                                           .init(color: .clear, location: 0.7), .init(color: .black.opacity(0.65), location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.black.opacity(0.4), lineWidth: 1))
    }

    var body: some View {
        let d = Array(TimeText.hh(date) + TimeText.mm(date)).compactMap { Int(String($0)) }
        let label = Color(hex: 0xA9A9B0)
        VStack(spacing: 6) {
            HStack {
                capText(L("Zählwerk") + " · \(TimeText.dayShort(date)) \(TimeText.numericDate(date))", 9.5, label)
                Spacer()
            }
            HStack(spacing: 6) {
                roll(d[0], max: 2); roll(d[1], max: 9)
                Spacer().frame(width: 6)
                roll(d[2], max: 5); roll(d[3], max: 9)
            }
            HStack { capText("Stunden", 9, label); Spacer(); capText("Minuten", 9, label) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .overlay {
            GeometryReader { g in
                ForEach(0..<4, id: \.self) { i in
                    Circle().fill(RadialGradient(colors: [Color(hex: 0x888888), Color(hex: 0x333333)], center: .topLeading, startRadius: 0, endRadius: 6))
                        .frame(width: 7, height: 7)
                        .position(x: i % 2 == 0 ? 8 : g.size.width - 8, y: i < 2 ? 8 : g.size.height - 8)
                }
            }
        }
    }
}

// MARK: - Lineal

struct RulerView: View {
    let date: Date

    var body: some View {
        let m = Double(TimeText.hour(date) * 60 + TimeText.minute(date))
        let ink = Color(hex: 0x141414)
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                bigText(TimeText.time(date), KFont.tallBold(44), size: 44, factor: 0.8, color: ink)
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    capText(TimeText.dayName(date), 10, ink)
                    capText(TimeText.longDate(date), 10, ink)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            Spacer(minLength: 0)
            GeometryReader { g in
                let ppm: CGFloat = 1.6, cx = g.size.width / 2
                let start = Int(m / 5) * 5 - 120
                ZStack(alignment: .topLeading) {
                    Rectangle().fill(ink).frame(height: 2)
                    ForEach(0..<49, id: \.self) { i in
                        let t = start + i * 5
                        let x = cx + CGFloat(Double(t) - m) * ppm
                        let major = t % 60 == 0, mid = t % 15 == 0
                        Rectangle().fill(ink).frame(width: 1.5, height: major ? 28 : mid ? 18 : 10).position(x: x, y: (major ? 28 : mid ? 18 : 10) / 2)
                        if major {
                            Text(String(format: "%02d:00", ((t / 60) % 24 + 24) % 24)).font(KFont.mono(11)).foregroundStyle(ink).fixedSize().position(x: x, y: 42)
                        } else if t % 30 == 0 {
                            Text(":30").font(KFont.mono(9)).foregroundStyle(ink.opacity(0.5)).fixedSize().position(x: x, y: 42)
                        }
                    }
                    Rectangle().fill(Color(hex: 0xE4572E)).frame(width: 3).frame(maxHeight: .infinity).position(x: cx, y: g.size.height / 2 - 4)
                }
            }
            .frame(height: 66)
        }
    }
}

// MARK: - Sanduhr

struct HourglassView: View {
    let date: Date

    var body: some View {
        let p = Double(TimeText.minute(date)) / 60
        let sand = Color(hex: 0xC8913F), wood = Color(hex: 0x6B4A2A), ink = Color(hex: 0x3B2A17)
        HStack(alignment: .top) {
            Canvasless(p: p, sand: sand, wood: wood).frame(width: 70, height: 134)
            Spacer()
            VStack(alignment: .trailing) {
                capText(TimeText.time(date), 10, ink.opacity(0.6))
                Spacer()
                bigText("\(60 - TimeText.minute(date))", KFont.tall(48), size: 48, factor: 0.8, color: ink)
                capText("min übrig", 9.5, ink.opacity(0.7)).padding(.top, 4)
            }
        }
        .padding(12)
    }

    /// Sanduhr aus Pfaden (ohne Canvas, damit es im Widget rendert).
    struct Canvasless: View {
        let p: Double
        let sand: Color
        let wood: Color

        var body: some View {
            GeometryReader { g in
                let sx = g.size.width / 70, sy = g.size.height / 134
                let top = Path { q in q.move(to: .init(x: 12 * sx, y: 8 * sy)); q.addLine(to: .init(x: 58 * sx, y: 8 * sy)); q.addLine(to: .init(x: 37 * sx, y: 64 * sy)); q.addLine(to: .init(x: 33 * sx, y: 64 * sy)); q.closeSubpath() }
                let bottom = Path { q in q.move(to: .init(x: 33 * sx, y: 70 * sy)); q.addLine(to: .init(x: 37 * sx, y: 70 * sy)); q.addLine(to: .init(x: 58 * sx, y: 126 * sy)); q.addLine(to: .init(x: 12 * sx, y: 126 * sy)); q.closeSubpath() }
                let topY = (10 + p * 50) * sy, botH = p * 52 * sy
                ZStack(alignment: .topLeading) {
                    top.fill(.white.opacity(0.35)); bottom.fill(.white.opacity(0.35))
                    Rectangle().fill(sand).frame(height: max(0, 64 * sy - topY)).offset(y: topY).mask(top)
                    Rectangle().fill(sand).frame(height: botH).offset(y: 126 * sy - botH).mask(bottom)
                    if p < 1 { Rectangle().fill(sand).frame(width: 1.4, height: max(0, 126 * sy - botH - 64 * sy)).offset(x: 34.3 * sx, y: 64 * sy) }
                    top.stroke(.black.opacity(0.25), lineWidth: 1); bottom.stroke(.black.opacity(0.25), lineWidth: 1)
                    RoundedRectangle(cornerRadius: 3).fill(wood).frame(width: 58 * sx, height: 6 * sy).offset(x: 6 * sx, y: 2 * sy)
                    RoundedRectangle(cornerRadius: 3).fill(wood).frame(width: 58 * sx, height: 6 * sy).offset(x: 6 * sx, y: 126 * sy)
                }
            }
        }
    }
}
