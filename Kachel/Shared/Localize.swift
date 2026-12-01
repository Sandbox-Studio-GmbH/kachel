import Foundation

/// Übersetzt einen festen Text zur Laufzeit. Schlüssel ist der deutsche Text (String-Katalog).
func L(_ key: String) -> String {
    Bundle.main.localizedString(forKey: key, value: key, table: nil)
}
