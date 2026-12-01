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

        try? "ok".write(to: docs.appendingPathComponent("sheets-done.txt"), atomically: true, encoding: .utf8)
    }
}
#endif
