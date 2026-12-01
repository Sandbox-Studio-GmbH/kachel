import SwiftUI
import EventKit
import WidgetKit

struct SetupView: View {
    @State private var calendarStatus = EKEventStore.authorizationStatus(for: .event)
    @State private var reminderStatus = EKEventStore.authorizationStatus(for: .reminder)
    @Environment(\.scenePhase) private var phase
    @State private var glass = SystemGlass.enabled

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    accessRow(title: "Kalender", detail: "Für das Widget „Monat“", icon: "calendar", status: calendarStatus) {
                        _ = try? await EventData.store.requestFullAccessToEvents()
                    }
                    accessRow(title: "Erinnerungen", detail: "Für das Widget „Erinnerungen“", icon: "checklist", status: reminderStatus) {
                        _ = try? await EventData.store.requestFullAccessToReminders()
                    }
                } header: {
                    Text("Zugriffe")
                } footer: {
                    Text("Die Daten bleiben auf deinem Gerät. Kachel hat keinen Server und sammelt nichts.")
                }

                Section {
                    Toggle(isOn: Binding(get: { SystemGlass.enabled }, set: { SystemGlass.enabled = $0; glass = $0; WidgetCenter.shared.reloadAllTimelines() })) {
                        Label("System-Transparenz (experimentell)", systemImage: "drop.halffull")
                    }
                } header: {
                    Text("Transparenz")
                } footer: {
                    Text("Mit System-Transparenz zeigen Widgets mit Hintergrund „Transparent“ oder „Milchglas“ dein echtes Wallpaper – ohne Screenshot. Ausschalten, falls Widgets nach einem iOS-Update falsch aussehen. Wirkt nach einem Neustart des iPhones vollständig.")
                }

                Section("Widgets") {
                    Button {
                        WidgetCenter.shared.reloadAllTimelines()
                    } label: {
                        Label("Alle Widgets aktualisieren", systemImage: "arrow.clockwise")
                    }
                    LabeledContent("Wetter-Ort", value: L("pro Widget einstellbar"))
                }

                Section("Über Kachel") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                    LabeledContent("Preis", value: L("Kostenlos, für immer"))
                    Link(destination: URL(string: "https://open-meteo.com")!) {
                        LabeledContent("Wetterdaten", value: "Open-Meteo.com (CC BY 4.0)")
                    }
                    NavigationLink("Schriften & Lizenzen") { LicensesView() }
                }
            }
            .navigationTitle("Einrichten")
            .onChange(of: phase) { refresh() }
        }
    }

    private func refresh() {
        calendarStatus = EKEventStore.authorizationStatus(for: .event)
        reminderStatus = EKEventStore.authorizationStatus(for: .reminder)
    }

    private func accessRow(title: String, detail: String, icon: String, status: EKAuthorizationStatus,
                           request: @escaping () async -> Void) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title3).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(L(title))
                Text(L(detail)).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            switch status {
            case .fullAccess:
                Label("Erlaubt", systemImage: "checkmark.circle.fill").labelStyle(.iconOnly).foregroundStyle(.green).font(.title3)
            case .notDetermined:
                Button("Erlauben") {
                    Task {
                        await request()
                        refresh()
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            default:
                Button("Einstellungen") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }
}

struct LicensesView: View {
    private let fonts: [(name: String, file: String)] = [
        ("Big Shoulders Display", "OFL-bigshouldersdisplay"),
        ("Doto", "OFL-doto"),
        ("Instrument Serif", "OFL-instrumentserif"),
        ("JetBrains Mono", "OFL-jetbrainsmono"),
        ("Space Grotesk", "OFL-spacegrotesk"),
    ]

    var body: some View {
        List {
            Section {
                Text("Alle Schriften stehen unter der SIL Open Font License 1.1. Die Wallpapers sind eigene, per Code generierte Motive.")
                    .font(.footnote)
            }
            ForEach(fonts, id: \.file) { f in
                NavigationLink(f.name) {
                    ScrollView {
                        Text(license(f.file)).font(.system(.footnote, design: .monospaced)).padding()
                    }
                    .navigationTitle(f.name)
                }
            }
        }
        .navigationTitle("Lizenzen")
    }

    private func license(_ file: String) -> String {
        guard let url = Bundle.main.url(forResource: file, withExtension: "txt"),
              let s = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        return s
    }
}
