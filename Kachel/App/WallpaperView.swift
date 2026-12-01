import SwiftUI
import UIKit

enum WallpaperFormat: String, CaseIterable, Identifiable {
    case iphone, duo
    var id: String { rawValue }
    var label: String { self == .iphone ? "iPhone" : "iPhone Duo" }
    var resolution: String { self == .iphone ? "1320 × 2868" : "2853 × 2853" }
    var aspect: CGFloat { self == .iphone ? 393.0 / 852.0 : 1 }
}

enum Wallpapers {
    static let all: [(id: String, name: String)] = [
        ("dusk", "Dusk Dots"), ("aurora", "Aurora"), ("paper", "Paper Mesh"), ("flow", "Flow"),
        ("bauhaus", "Bauhaus"), ("phosphor", "Phosphor"), ("noir", "Noir"),
    ]

    private static let cache = NSCache<NSString, UIImage>()

    static func thumb(_ id: String, format: WallpaperFormat) -> UIImage? {
        let key = "\(id)-\(format.rawValue)" as NSString
        if let img = cache.object(forKey: key) { return img }
        guard let url = Bundle.main.url(forResource: "\(id)-\(format.rawValue)", withExtension: "jpg", subdirectory: "Wallpapers/thumbs"),
              let img = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(img, forKey: key)
        return img
    }

    static func fullURL(_ id: String, format: WallpaperFormat) -> URL? {
        Bundle.main.url(forResource: "\(id)-\(format.rawValue)", withExtension: "jpg", subdirectory: "Wallpapers")
    }
}

struct WallpaperView: View {
    @State private var format: WallpaperFormat = UIScreen.main.bounds.width > 430 ? .duo : .iphone
    @State private var selected: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("Format", selection: $format) {
                        ForEach(WallpaperFormat.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Text("Per Code generiert, frei von Fremdlizenzen. Tippe auf ein Motiv, um es in Fotos zu sichern – dann in den Einstellungen unter „Hintergrundbild“ setzen.")
                        .font(KFont.ui(14))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: format == .iphone ? 150 : 220), spacing: 14)], spacing: 18) {
                        ForEach(Wallpapers.all, id: \.id) { w in
                            Button { selected = w.id } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    thumb(w.id)
                                    Text(w.name).font(KFont.ui(15, bold: true)).foregroundStyle(.primary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Wallpapers")
            .sheet(item: Binding(get: { selected.map { SelectedWallpaper(id: $0) } }, set: { selected = $0?.id })) { s in
                WallpaperDetail(id: s.id, format: format)
            }
        }
    }

    private func thumb(_ id: String) -> some View {
        Color.clear
            .aspectRatio(format.aspect, contentMode: .fit)
            .overlay {
                if let img = Wallpapers.thumb(id, format: format) {
                    Image(uiImage: img).resizable().scaledToFill()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.08)))
    }
}

private struct SelectedWallpaper: Identifiable { let id: String }

struct WallpaperDetail: View {
    let id: String
    let format: WallpaperFormat
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var saver = PhotoSaver()

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Group {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFit()
                    } else if let t = Wallpapers.thumb(id, format: format) {
                        Image(uiImage: t).resizable().scaledToFit()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .frame(maxHeight: .infinity)

                Text(verbatim: "\(format.label) · \(format.resolution) px").font(KFont.mono(12, bold: false)).foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    Button {
                        if let image { saver.save(image) }
                    } label: {
                        Label(saver.state.label, systemImage: saver.state.icon)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(image == nil || saver.state == .saved)

                    if let url = Wallpapers.fullURL(id, format: format) {
                        ShareLink(item: url) { Image(systemName: "square.and.arrow.up").padding(.horizontal, 6) }
                            .buttonStyle(.bordered)
                    }
                }
                .controlSize(.large)
            }
            .padding(20)
            .navigationTitle(Wallpapers.all.first { $0.id == id }?.name ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
            .task {
                guard let url = Wallpapers.fullURL(id, format: format) else { return }
                image = await Task.detached { UIImage(contentsOfFile: url.path) }.value
            }
        }
    }
}

@Observable
final class PhotoSaver: NSObject {
    enum State: Equatable {
        case idle, saving, saved, failed
        var label: String {
            switch self {
            case .idle: L("In Fotos sichern")
            case .saving: L("Speichere …")
            case .saved: L("Gesichert")
            case .failed: L("Fehlgeschlagen – erneut")
            }
        }
        var icon: String {
            switch self {
            case .idle, .saving: "square.and.arrow.down"
            case .saved: "checkmark"
            case .failed: "exclamationmark.triangle"
            }
        }
    }

    var state: State = .idle

    func save(_ image: UIImage) {
        state = .saving
        UIImageWriteToSavedPhotosAlbum(image, self, #selector(done(_:didFinishSavingWithError:contextInfo:)), nil)
    }

    @objc private func done(_ image: UIImage, didFinishSavingWithError error: Error?, contextInfo: UnsafeRawPointer) {
        state = error == nil ? .saved : .failed
    }
}
