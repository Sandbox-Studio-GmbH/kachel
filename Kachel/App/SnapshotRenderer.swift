#if DEBUG
import SwiftUI
import WidgetKit

/// Debug: Start mit `-renderSnapshots` rendert alle Widgets je Stil als PNG in den Documents-Ordner.
enum SnapshotRenderer {
    static func famsWithDuo(_ k: VariantKind) -> [WidgetFamily] {
        var f = k.families
        if k.supportsDuoPortrait, #available(iOS 27.0, *) { f.append(.systemExtraLargePortrait) }
        return f
    }

    @MainActor
    static func runIfRequested() {
        guard ProcessInfo.processInfo.arguments.contains("-renderSnapshots") else { return }
        let date = Calendar.current.date(bySettingHour: 14, minute: 37, second: 0, of: .now) ?? .now
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        for style in KachelStyle.allCases {
            let sheet = VStack(alignment: .leading, spacing: 24) {
                ForEach(Catalog.items) { item in
                    HStack(alignment: .top, spacing: 20) {
                        ForEach(item.families, id: \.self) { fam in
                            WidgetPreview(item: item, family: fam, theme: style.theme, date: date)
                        }
                    }
                }
            }
            .padding(30)
            .background(Color(hex: 0x2A2A30))
            .environment(\.colorScheme, .dark)

            let r = ImageRenderer(content: sheet)
            r.scale = 2
            if let img = r.uiImage, let data = img.pngData() {
                try? data.write(to: docs.appendingPathComponent("sheet-\(style.rawValue).png"))
            }
        }
        for (n, start) in stride(from: 0, to: VariantKind.allCases.count, by: 4).enumerated() {
            let name = "variants-\(n)", kinds = Array(VariantKind.allCases[start..<min(start + 4, VariantKind.allCases.count)])
            let sheet = VStack(alignment: .leading, spacing: 24) {
                ForEach(kinds) { k in
                    HStack(alignment: .top, spacing: 20) {
                        ForEach(famsWithDuo(k), id: \.self) { fam in
                            VariantPreview(kind: k, family: fam, date: date)
                        }
                    }
                }
            }
            .padding(30)
            .background(Color(hex: 0x2A2A30))
            let r = ImageRenderer(content: sheet)
            r.scale = 2
            if let img = r.uiImage, let data = img.pngData() {
                try? data.write(to: docs.appendingPathComponent("sheet-\(name).png"))
            }
        }
        // Klar-Modus (nachgeahmt): Klassiker + alle Varianten
        let clearSheets: [(String, AnyView)] = [
            ("clear-classic", AnyView(VStack(alignment: .leading, spacing: 20) {
                ForEach(Catalog.items) { item in
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(item.families, id: \.self) { fam in WidgetPreview(item: item, family: fam, theme: KachelStyle.paper.theme, date: date, clear: true) }
                    }
                }
            })),
        ] + stride(from: 0, to: VariantKind.allCases.count, by: 5).enumerated().map { n, start in
            ("clear-variants-\(n)", AnyView(VStack(alignment: .leading, spacing: 20) {
                ForEach(Array(VariantKind.allCases[start..<min(start + 5, VariantKind.allCases.count)])) { k in
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(k.families, id: \.self) { fam in VariantPreview(kind: k, family: fam, date: date, clear: true) }
                    }
                }
            }))
        }
        let lockSheet = AnyView(VStack(alignment: .leading, spacing: 18) {
            ForEach(LockKind.allCases) { k in
                HStack(alignment: .top, spacing: 16) {
                    ForEach(k.families, id: \.self) { fam in LockPreview(kind: k, family: fam, date: date) }
                }
            }
        })
        for (name, view) in clearSheets + [("lock", lockSheet)] {
            let r = ImageRenderer(content: view.padding(30).background(Color(hex: 0x2A2A30))); r.scale = 2
            if let out = r.uiImage?.pngData() { try? out.write(to: docs.appendingPathComponent("sheet-\(name).png")) }
        }

        // Einzelbilder für App-Store-Screenshots (transparenter Hintergrund wo „Transparent“)
        if ProcessInfo.processInfo.arguments.contains("-renderStore") {
            let dir = docs.appendingPathComponent("store", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let now = Date()
            func classic(_ id: String, _ style: KachelStyle, _ fam: WidgetFamily) -> AnyView {
                AnyView(WidgetPreview(item: Catalog.items.first { $0.id == id }!, family: fam, theme: style.theme, date: now).shadow(radius: 0))
            }
            func variant(_ k: VariantKind, _ fam: WidgetFamily, wallpaper: WallpaperChoice = .aurora) -> AnyView {
                var c = VariantContext.sample; c.wallpaper = wallpaper
                return AnyView(VariantPreview(kind: k, family: fam, date: now, ctx: c))
            }
            func floating(_ k: VariantKind, _ fam: WidgetFamily) -> AnyView {
                let size = WidgetSize.of(fam)
                return AnyView(VariantView(kind: k, date: now, family: fam, ctx: .sample).frame(width: size.width, height: size.height))
            }
            func frosted(_ id: String, _ fam: WidgetFamily) -> AnyView {
                let size = WidgetSize.of(fam)
                return AnyView(Catalog.items.first { $0.id == id }!.view(now, KachelStyle.aurora.theme, fam)
                    .frame(width: size.width, height: size.height)
                    .background(Color.white.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1)))
            }
            func lock(_ k: LockKind, _ fam: WidgetFamily) -> AnyView {
                let size = WidgetSize.of(fam)
                return AnyView(LockView(kind: k, date: now, family: fam, data: .sample).frame(width: size.width, height: size.height)
                    .foregroundStyle(.white).environment(\.colorScheme, .dark))
            }
            var items: [(String, AnyView)] = [
                ("tall-m-dusk", classic("tall", .dusk, .systemMedium)),
                ("flip-s-dusk", classic("flip", .dusk, .systemSmall)),
                ("weather-s-dusk", classic("weather", .dusk, .systemSmall)),
                ("calendar-m-dusk", classic("calendar", .dusk, .systemMedium)),
                ("word-l-paper", classic("word", .paper, .systemLarge)),
                ("reminders-s-paper", classic("reminders", .paper, .systemSmall)),
                ("progress-s-paper", classic("progress", .paper, .systemSmall)),
                ("matrix-s-phosphor", classic("matrix", .phosphor, .systemSmall)),
                ("nixie-m", variant(.nixie, .systemMedium)),
                ("lcd-s", variant(.lcd, .systemSmall)),
                ("orbit-s", variant(.orbit, .systemSmall)),
                ("poster-l", variant(.poster, .systemLarge)),
                ("moon-m", variant(.moon, .systemMedium)),
                ("sun-m", variant(.sun, .systemMedium)),
                ("departures-m", variant(.departures, .systemMedium)),
                ("counter-m", variant(.counter, .systemMedium)),
                ("float-l", floating(.float, .systemLarge)),
                ("float-m", floating(.float, .systemMedium)),
                ("outline-s", floating(.outline, .systemSmall)),
                ("band-m", floating(.band, .systemMedium)),
                ("frost-tall-m", frosted("tall", .systemMedium)),
                ("frost-calendar-s", frosted("calendar", .systemSmall)),
                ("frost-weather-s", frosted("weather", .systemSmall)),
                ("lock-word-r", lock(.word, .accessoryRectangular)),
                ("lock-weather-c", lock(.weather, .accessoryCircular)),
                ("lock-moon-c", lock(.moon, .accessoryCircular)),
                ("lock-next-r", lock(.next, .accessoryRectangular)),
                ("lock-sun-c", lock(.sun, .accessoryCircular)),
                ("lock-countdown-i", lock(.countdown, .accessoryInline)),
            ]
            if #available(iOS 27.0, *) {
                items += [("nixie-xlp", variant(.nixie, .systemExtraLargePortrait)),
                          ("orbit-xlp", variant(.orbit, .systemExtraLargePortrait)),
                          ("float-xlp", floating(.float, .systemExtraLargePortrait))]
            }
            for (name, view) in items {
                let r = ImageRenderer(content: view)
                r.scale = 3
                r.isOpaque = false
                if let data = r.uiImage?.pngData() { try? data.write(to: dir.appendingPathComponent("\(name).png")) }
            }
        }
        try? "ok".write(to: docs.appendingPathComponent("sheets-done.txt"), atomically: true, encoding: .utf8)
    }
}
#endif
