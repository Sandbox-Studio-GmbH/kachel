import SwiftUI

@main
struct KachelApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @AppStorage("style") private var styleRaw = KachelStyle.dusk.rawValue

    var body: some View {
        let style = KachelStyle(rawValue: styleRaw) ?? .dusk
        TabView {
            GalleryView(style: Binding(get: { style }, set: { styleRaw = $0.rawValue }))
                .tabItem { Label("Widgets", systemImage: "square.grid.2x2.fill") }
            WallpaperView()
                .tabItem { Label("Wallpapers", systemImage: "photo.on.rectangle.angled") }
            SetupView()
                .tabItem { Label("Einrichten", systemImage: "gearshape.fill") }
        }
        .tint(style.theme.acc)
        .preferredColorScheme(.dark)
        #if DEBUG
        .task { SnapshotRenderer.runIfRequested() }
        #endif
    }
}
