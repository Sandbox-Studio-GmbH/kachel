import SwiftUI

// MARK: - Schwebend

struct FloatingView: View {
    let date: Date
    let f: Fam

    private func digits(_ s: String, _ size: CGFloat) -> some View {
        bigText(s, KFont.tall(size), size: size)
            .softShadow(.black.opacity(0.35), radius: 8, y: 2)
    }

    private var caption: some View {
        capText("\(TimeText.dayName(date)) · \(TimeText.longDate(date))", 11)
            .softShadow(.black.opacity(0.5), radius: 4)
    }

    var body: some View {
        let h = TimeText.hh(date), m = TimeText.mm(date)
        switch f {
        case .s:
            VStack(alignment: .leading, spacing: 12) {
                digits(h, 76)
                digits(m, 76)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(16)
        case .m:
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) { digits(h, 140); digits(m, 140) }
                caption
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(18)
        case .l:
            VStack(alignment: .leading, spacing: 16) {
                Spacer(minLength: 0)
                HStack(spacing: 18) { digits(h, 230); digits(m, 230) }
                caption
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        case .xlp:
            VStack(alignment: .leading, spacing: 22) {
                Spacer(minLength: 0)
                digits(h, 290)
                digits(m, 290)
                caption
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(22)
        }
    }
}

// MARK: - Glas

struct GlassSurface: View {
    var body: some View {
        ZStack {
            ContainerRelativeShape()
                .fill(LinearGradient(colors: [.white.opacity(0.24), .white.opacity(0.06), .white.opacity(0.12)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            ContainerRelativeShape()
                .fill(RadialGradient(colors: [.white.opacity(0.3), .clear], center: UnitPoint(x: 0.2, y: 0), startRadius: 0, endRadius: 140))
            ContainerRelativeShape()
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.15), .white.opacity(0.35)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: 1.2)
        }
    }
}

struct GlassView: View {
    let date: Date
    let f: Fam

    var body: some View {
        ZStack {
            GlassSurface()
            if f == .s {
                VStack(alignment: .leading) {
                    capText("\(TimeText.dayShort(date)) \(TimeText.dayMonthShort(date))", 10.5)
                    Spacer()
                    bigText(TimeText.time(date), KFont.tall(58), size: 58)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            } else {
                HStack {
                    bigText(TimeText.time(date), KFont.tall(100), size: 100)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 6) {
                        Text(TimeText.dayName(date).uppercased()).font(KFont.tallBold(24)).foregroundStyle(.white)
                        capText("\(TimeText.longDate(date)) · \(TimeText.weekLabel(date))", 10, .white.opacity(0.85))
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .softShadow(.black.opacity(0.12), radius: 6)
    }
}

// MARK: - Schablone

struct StencilView: View {
    @Environment(\.kachelClear) private var clear
    let date: Date
    let f: Fam
    private let paper = Color(hex: 0xF6F2EA)
    private let ink = Color(hex: 0x1A1814)

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            ContainerRelativeShape().fill(paper.opacity(clear ? 0.85 : 0.95))
            Group {
                if f == .s {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(TimeText.hh(date)).tightLine(66)
                        Text(TimeText.mm(date)).tightLine(66)
                    }
                    .font(KFont.tallBold(88))
                    .padding(.leading, 14)
                    .padding(.bottom, 12)
                } else {
                    Text(TimeText.time(date))
                        .font(KFont.tallBold(128))
                        .tracking(-1)
                        .tightLine(96)
                        .padding(.leading, 16)
                        .padding(.bottom, 14)
                }
            }
            .blendMode(.destinationOut)
            // Im Klar-Modus wird auch das Datum ausgestanzt (sonst Weiß auf Weiß).
            capText(f == .s ? TimeText.dayShort(date) : "\(TimeText.dayName(date)) \(TimeText.numericDate(date))", 10, ink)
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .blendMode(clear ? .destinationOut : .normal)
        }
        .compositingGroup()
    }
}

// MARK: - Kontur

struct OutlineView: View {
    let date: Date
    let f: Fam

    var body: some View {
        let progress = Double(TimeText.minute(date)) / 60
        switch f {
        case .s:
            ZStack {
                Circle().stroke(.white.opacity(0.25), lineWidth: 1.5).padding(8)
                Circle().trim(from: 0, to: max(0.002, progress))
                    .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90)).padding(8)
                    .softShadow(.black.opacity(0.4), radius: 2)
                VStack(spacing: 2) {
                    OutlinedText(text: TimeText.hh(date), font: KFont.tallBold(64), width: 1.4)
                        .softShadow(.black.opacity(0.35), radius: 6)
                    capText(":" + TimeText.mm(date), 11).softShadow(.black.opacity(0.5), radius: 3)
                }
            }
        default:
            let size: CGFloat = f == .m ? 124 : 190
            HStack(alignment: .center) {
                HStack(spacing: 0) {
                    OutlinedText(text: TimeText.hh(date), font: KFont.tallBold(size), width: 1.6)
                    OutlinedText(text: TimeText.mm(date), font: KFont.tallBold(size), width: 1.6).opacity(0.55)
                }
                .softShadow(.black.opacity(0.35), radius: 6)
                Spacer(minLength: 0)
                capText("\(TimeText.dayName(date)) \(TimeText.numericDate(date))", 10.5)
                    .fixedSize()
                    .rotationEffect(.degrees(90))
                    .frame(width: 14)
                    .softShadow(.black.opacity(0.5), radius: 3)
            }
            .padding(.horizontal, 18)
        }
    }
}

// MARK: - Band

struct BandView: View {
    let date: Date
    let f: Fam

    var body: some View {
        let h: CGFloat = f == .s ? 58 : 72
        VStack {
            Spacer()
            ZStack {
                Rectangle().fill(.white.opacity(0.16))
                VStack { Rectangle().fill(.white.opacity(0.45)).frame(height: 1); Spacer(); Rectangle().fill(.white.opacity(0.2)).frame(height: 1) }
                HStack {
                    bigText(TimeText.time(date), KFont.tall(f == .s ? 42 : 56), size: f == .s ? 42 : 56)
                        .softShadow(.black.opacity(0.25), radius: 6)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 3) {
                        capText(TimeText.dayShort(date), 10)
                        capText("\(TimeText.dayMonthShort(date))", 10)
                    }
                    .softShadow(.black.opacity(0.4), radius: 3)
                }
                .padding(.horizontal, 16)
            }
            .frame(height: h)
            Spacer()
            if f == .l { Spacer() }
        }
    }
}
