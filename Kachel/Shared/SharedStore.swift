import SwiftUI

/// Gemeinsamer Speicher von App und Widget (App Group).
enum SharedStore {
    static let group = "group.dev.sandbox-studios.kachel"
    static var container: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) }
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }
}

