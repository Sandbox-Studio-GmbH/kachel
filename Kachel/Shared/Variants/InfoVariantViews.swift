import SwiftUI

private var hm: DateFormatter { let f = DateFormatter(); f.dateFormat = TimeText.uses24h ? "HH:mm" : "h:mm"; return f }

// MARK: - Sonnenbogen

struct SunArcView: View {
    let date: Date
    let f: Fam
    let ctx: VariantContext

    var body: some View {
        let sun = ctx.sun ?? Astro.sunTimes(lat: Astro.berlin.lat, lon: Astro.berlin.lon, on: date)
        let rise = sun?.rise ?? date, set = sun?.set ?? date
        let isDay = date >= rise && date <= set
        let t = min(1, max(0, date.timeIntervalSince(rise) / max(1, set.timeIntervalSince(rise))))
        let left = isDay ? set.timeIntervalSince(date) : (date < rise ? rise.timeIntervalSince(date) : rise.addingTimeInterval(86_400).timeIntervalSince(date))
        let lh = Int(left / 3600), lm = Int(left.truncatingRemainder(dividingBy: 3600) / 60)
        let info = isDay ? String(localized: "Noch \(lh) h \(lm) min Tageslicht") : String(localized: "Sonnenaufgang in \(lh) h \(lm) min")
        let timeSize: CGFloat = f == .m ? 40 : f == .l ? 64 : 84
        let arcH: CGFloat = f == .m ? 72 : f == .l ? 200 : 300

        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    bigText(TimeText.time(date), KFont.tall(timeSize), size: timeSize)
                    Text(info).font(KFont.ui(11.5, bold: true)).foregroundStyle(.white.opacity(0.88))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    capText("\(TimeText.dayShort(date)) \(TimeText.dayMonthShort(date))", 10, .white.opacity(0.85))
                    capText(ctx.city, 10, .white.opacity(0.85))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            Spacer(minLength: 0)
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                let base = h - 20, rx = w / 2 - 26, ry = max(26, h - 40), cx = w / 2
                let pt: (Double) -> CGPoint = { tt in
                    let th = Double.pi * (1 - tt)
                    return CGPoint(x: cx + rx * cos(th), y: base - ry * sin(th))
                }
                ZStack(alignment: .topLeading) {
                    Path { p in for k in 0...60 { let q = pt(Double(k) / 60); k == 0 ? p.move(to: q) : p.addLine(to: q) } }
                        .stroke(.white.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))
                    if isDay {
                        Path { p in for k in 0...60 { let q = pt(t * Double(k) / 60); k == 0 ? p.move(to: q) : p.addLine(to: q) } }
                            .stroke(Color(hex: 0xFFD98A), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                    Path { p in p.move(to: .init(x: 10, y: base)); p.addLine(to: .init(x: w - 10, y: base)) }
                        .stroke(.white.opacity(0.5), lineWidth: 1)
                    if isDay {
                        let s = pt(t)
                        Circle().fill(Color(hex: 0xFFD98A).opacity(0.28)).frame(width: 34, height: 34).position(s)
                        Circle().fill(Color(hex: 0xFFE7A8)).frame(width: 16, height: 16).position(s)
                    } else {
                        Circle().fill(Color(hex: 0xDFE4FF).opacity(0.75)).frame(width: 12, height: 12).position(x: cx, y: base + 10)
                    }
                    capText("↑ " + hm.string(from: rise), 9, .white.opacity(0.75)).fixedSize().position(x: max(cx - rx, 36), y: base + 11)
                    capText("↓ " + hm.string(from: set), 9, .white.opacity(0.75)).fixedSize().position(x: min(cx + rx, w - 36), y: base + 11)
                }
            }
            .frame(height: arcH)
        }
    }
}

// MARK: - Mond

struct MoonShape: Shape {
    let phase: Double

    func path(in r: CGRect) -> Path {
        let cx = r.midX, cy = r.midY, rad = min(r.width, r.height) / 2
        let side: Double = phase < 0.5 ? 1 : -1
        let k = cos(2 * .pi * phase)
        var p = Path()
        for i in 0...60 { // Rand auf der beleuchteten Seite, oben → unten
            let a = -Double.pi / 2 + Double.pi * Double(i) / 60
            let pt = CGPoint(x: cx + side * rad * cos(a), y: cy + rad * sin(a))
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        for i in 0...60 { // Terminator, unten → oben
            let a = Double.pi / 2 - Double.pi * Double(i) / 60
            p.addLine(to: CGPoint(x: cx + side * rad * k * cos(a), y: cy + rad * sin(a)))
        }
        p.closeSubpath()
        return p
    }
}

struct MoonDisc: View {
    @Environment(\.kachelClear) private var clear
    let phase: Double
    var body: some View {
        ZStack {
            Circle().fill(.white.opacity(0.05)).scaleEffect(1.15)
            Circle().fill(clear ? Color.white.opacity(0.16) : Color(hex: 0x23263A))
            MoonShape(phase: phase)
                .fill(RadialGradient(colors: [Color(hex: 0xFBF8EF), Color(hex: 0xCFC8B4)], center: UnitPoint(x: 0.4, y: 0.35), startRadius: 0, endRadius: 60))
            GeometryReader { g in
                let s = g.size.width
                ForEach([(0.38, 0.36, 0.07), (0.6, 0.58, 0.09), (0.44, 0.66, 0.04), (0.64, 0.3, 0.035)], id: \.0) { x, y, r in
                    Circle().fill(.black.opacity(0.07)).frame(width: s * r * 2, height: s * r * 2).position(x: s * x, y: s * y)
                }
            }
            .mask(MoonShape(phase: phase))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct MoonView: View {
    let date: Date
    let f: Fam

    var body: some View {
        let ph = Astro.moonPhase(date)
        let ill = Int(Astro.moonIllumination(ph) * 100)
        let next = Int((((ph < 0.5 ? 0.5 : 1.5) - ph) * 29.53).rounded())
        let fg = Color(hex: 0xE9E6DC)
        if f == .s {
            ZStack(alignment: .bottomLeading) {
                MoonDisc(phase: ph).frame(width: 82, height: 82).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(8)
                VStack(alignment: .leading, spacing: 5) {
                    Text(Astro.moonName(ph)).font(KFont.serif(19, italic: true)).foregroundStyle(fg).lineLimit(2).minimumScaleFactor(0.7)
                    capText(String(localized: "\(ill)% beleuchtet"), 9.5, fg.opacity(0.6))
                }
                .padding(14)
            }
        } else {
            HStack(spacing: 16) {
                MoonDisc(phase: ph).frame(width: 128, height: 128)
                VStack(alignment: .leading, spacing: 0) {
                    capText("\(TimeText.dayShort(date)) \(TimeText.dayMonthShort(date))", 10, fg.opacity(0.6))
                    Spacer(minLength: 0)
                    Text(Astro.moonName(ph)).font(KFont.serif(25, italic: true)).foregroundStyle(fg).lineLimit(1).minimumScaleFactor(0.6)
                    capText(ph < 0.5 ? String(localized: "\(ill)% · Vollmond in \(next) T") : String(localized: "\(ill)% · Neumond in \(next) T"), 9.5, fg.opacity(0.6)).padding(.top, 5)
                    Spacer(minLength: 0)
                    bigText(TimeText.time(date), KFont.tall(32), size: 32, color: fg)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
        }
    }
}

// MARK: - Weltzeit

struct WorldView: View {
    @Environment(\.kachelClear) private var clear
    let date: Date
    let f: Fam
    static let cities: [(String, String)] = [("Berlin", "Europe/Berlin"), ("New York", "America/New_York"), ("Tokio", "Asia/Tokyo"),
                                             ("Sydney", "Australia/Sydney"), ("San Francisco", "America/Los_Angeles"), ("Dubai", "Asia/Dubai")]

    var body: some View {
        let ink = Color(hex: 0x1A1814)
        VStack(spacing: 0) {
            ForEach(Array(Self.cities.prefix(f == .m ? 3 : 6).enumerated()), id: \.offset) { i, c in
                let tz = TimeZone(identifier: c.1) ?? .current
                var cal = Calendar(identifier: .gregorian)
                let _ = cal.timeZone = tz
                let hh = cal.component(.hour, from: date), mm = cal.component(.minute, from: date)
                let diffH = Double(tz.secondsFromGMT(for: date) - TimeZone.current.secondsFromGMT(for: date)) / 3600
                let diffS = diffH == 0 ? L("Lokal") : String(format: "%+g h", diffH)
                VStack(spacing: 4) {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: "\((7..<18).contains(hh) ? "☀︎" : "☾") \(L(c.0))").font(KFont.ui(14, bold: true)).foregroundStyle(ink)
                            Text(diffS).font(KFont.mono(9.5, bold: false)).foregroundStyle(ink.opacity(0.45))
                        }
                        Spacer()
                        Text(String(format: "%02d:%02d", hh, mm)).font(KFont.tall(30)).foregroundStyle(ink).tightLine(26)
                    }
                    if f != .m {
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                let night = clear ? Color.white.opacity(0.18) : Color(hex: 0x2B2F4A)
                                let day = clear ? Color.white.opacity(0.5) : Color(hex: 0xF3C467)
                                Capsule().fill(LinearGradient(stops: [
                                    .init(color: night, location: 0), .init(color: night, location: 0.29),
                                    .init(color: day, location: 0.29), .init(color: day, location: 0.75),
                                    .init(color: night, location: 0.75), .init(color: night, location: 1),
                                ], startPoint: .leading, endPoint: .trailing))
                                RoundedRectangle(cornerRadius: 1).fill(Color(hex: 0xE4572E)).frame(width: 2, height: 11)
                                    .offset(x: g.size.width * CGFloat(hh * 60 + mm) / 1440 - 1)
                            }
                        }
                        .frame(height: 5)
                    }
                }
                .padding(.vertical, 6)
                if i < (f == .m ? 2 : 5) { Rectangle().fill(.black.opacity(0.08)).frame(height: 1) }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - Countdown

struct CountdownView: View {
    let date: Date
    let f: Fam
    let ctx: VariantContext

    var body: some View {
        let cal = Calendar.current
        let days = max(0, cal.dateComponents([.day], from: cal.startOfDay(for: date), to: cal.startOfDay(for: ctx.countdownDate)).day ?? 0)
        let fg = Color(hex: 0xFFF4E8)
        let number = VStack(alignment: .leading, spacing: 4) {
            bigText(days == 0 ? L("Heute") : "\(days)", KFont.tallBold(days == 0 ? 56 : 84), size: days == 0 ? 56 : 84, factor: 0.8, color: fg)
            Text(days == 0 ? ctx.countdownTitle : (days == 1 ? String(localized: "Tag bis \(ctx.countdownTitle)") : String(localized: "Tage bis \(ctx.countdownTitle)")))
                .font(KFont.serif(f == .s ? 17 : 19, italic: true)).foregroundStyle(fg)
                .lineLimit(2).minimumScaleFactor(0.7)
        }
        if f == .s {
            VStack(alignment: .leading) {
                capText("✦ Countdown", 10, fg.opacity(0.75))
                Spacer()
                number
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(15)
        } else {
            HStack(spacing: 16) {
                VStack(alignment: .leading) {
                    capText("✦ Countdown", 10, fg.opacity(0.75))
                    Spacer()
                    number
                }
                VStack(alignment: .leading, spacing: 8) {
                    capText("Die letzten 24 Tage", 9, fg.opacity(0.75))
                    let passed = max(0, 24 - days)
                    VStack(spacing: 5) {
                        ForEach(0..<3, id: \.self) { r in
                            HStack(spacing: 5) {
                                ForEach(0..<8, id: \.self) { c in
                                    let i = r * 8 + c
                                    Circle().fill(i < passed ? fg : (i == passed && days > 0 ? Color(hex: 0xFFD23D) : fg.opacity(0.18)))
                                        .shadow(color: i == passed && days > 0 ? Color(hex: 0xFFD23D) : .clear, radius: 4)
                                        .aspectRatio(1, contentMode: .fit)
                                }
                            }
                        }
                    }
                }
                .frame(width: 150)
            }
            .padding(15)
        }
    }
}

// MARK: - Abfahrt

struct DeparturesView: View {
    @Environment(\.kachelClear) private var clear
    let date: Date
    let f: Fam
    let ctx: VariantContext
    private let amber = Color(hex: 0xFFD23D)

    var body: some View {
        let limit = f == .m ? 3 : f == .l ? 8 : 13
        let rows = ctx.events.filter { $0.end > date }.prefix(limit)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("ABFAHRT").font(KFont.mono(13)).tracking(1.8).foregroundStyle(amber)
                Spacer()
                Text(TimeText.time(date)).font(KFont.mono(18)).foregroundStyle(.white).contentTransition(.numericText())
            }
            .padding(.bottom, 7)
            Rectangle().fill(amber.opacity(0.25)).frame(height: 1).padding(.bottom, 2)
            if !ctx.eventsAuthorized {
                Text("Kalenderzugriff in der Kachel-App erlauben").font(KFont.mono(11, bold: false)).foregroundStyle(.white.opacity(0.6)).padding(.top, 8)
            } else if rows.isEmpty {
                Text("Heute keine Abfahrten mehr").font(KFont.mono(11, bold: false)).foregroundStyle(.white.opacity(0.6)).padding(.top, 8)
            }
            ForEach(Array(rows)) { e in
                let diff = Int(e.start.timeIntervalSince(date) / 60)
                HStack(spacing: 8) {
                    Text(e.allDay ? L("ganzt.") : hm.string(from: e.start)).foregroundStyle(amber).frame(width: 46, alignment: .leading)
                    Text(e.title).foregroundStyle(Color(hex: 0xF4F1E6)).lineLimit(1)
                    Spacer(minLength: 4)
                    if diff <= 0 {
                        Text("JETZT").font(KFont.mono(9.5)).foregroundStyle(clear ? amber : Color(hex: 0x0C0E11))
                            .padding(.horizontal, 4).padding(.vertical, 2)
                            .background { if clear { RoundedRectangle(cornerRadius: 3).stroke(amber, lineWidth: 1) } else { RoundedRectangle(cornerRadius: 3).fill(amber) } }
                            .widgetAccentable()
                    } else {
                        Text(diff >= 60 ? String(localized: "in \(diff / 60) h") : String(localized: "in \(diff) min")).font(KFont.mono(9.5, bold: false)).foregroundStyle(Color(hex: 0x5BE38A))
                    }
                }
                .font(KFont.mono(11.5, bold: false))
                .padding(.vertical, 5.5)
                .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.06)).frame(height: 1) }
            }
            Spacer(minLength: 0)
        }
        .padding(15)
    }
}
