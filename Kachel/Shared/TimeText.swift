import Foundation

/// Datums- und Zeittexte – sprach- und regionsabhängig (Deutsch/Englisch).
enum TimeText {
    static var cal: Calendar { Calendar.current }
    static var isGerman: Bool { (Locale.current.language.languageCode?.identifier ?? "de") == "de" }

    private static func formatter(_ template: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = .current
        f.setLocalizedDateFormatFromTemplate(template)
        return f
    }

    private static let symbols: DateFormatter = { let f = DateFormatter(); f.locale = .current; return f }()

    /// Folgt der 12/24-Stunden-Einstellung des Systems.
    static var uses24h: Bool {
        let f = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "H"
        return f.contains("H") || f.contains("k")
    }

    static func hour(_ d: Date) -> Int { cal.component(.hour, from: d) }
    static func minute(_ d: Date) -> Int { cal.component(.minute, from: d) }
    /// Anzeige-Stunde (12 h ohne AM/PM, wenn das System so eingestellt ist).
    static func displayHour(_ d: Date) -> Int {
        let h = hour(d)
        return uses24h ? h : (h % 12 == 0 ? 12 : h % 12)
    }
    static func hh(_ d: Date) -> String { String(format: "%02d", displayHour(d)) }
    static func mm(_ d: Date) -> String { String(format: "%02d", minute(d)) }
    static func time(_ d: Date) -> String { "\(hh(d)):\(mm(d))" }

    static func dayName(_ d: Date) -> String { symbols.standaloneWeekdaySymbols[cal.component(.weekday, from: d) - 1] }
    /// „DI“ / „TUE“
    static func dayShort(_ d: Date) -> String { weekdayShort(cal.component(.weekday, from: d)) }
    static func weekdayShort(_ weekday: Int) -> String {
        let s = symbols.shortStandaloneWeekdaySymbols[weekday - 1].replacingOccurrences(of: ".", with: "").uppercased()
        return String(s.prefix(isGerman ? 2 : 3))
    }
    static func dayOfMonth(_ d: Date) -> Int { cal.component(.day, from: d) }
    static func monthName(_ d: Date) -> String { symbols.standaloneMonthSymbols[cal.component(.month, from: d) - 1] }
    static func monthShort(_ d: Date) -> String {
        String(symbols.shortStandaloneMonthSymbols[cal.component(.month, from: d) - 1].replacingOccurrences(of: ".", with: "").uppercased().prefix(3))
    }
    /// „1. Dezember“ / „December 1“
    static func longDate(_ d: Date) -> String { formatter("dMMMM").string(from: d) }
    /// „01.12.“ / „12/01“
    static func numericDate(_ d: Date) -> String { formatter("ddMM").string(from: d) }
    /// „01.12.2026“ / „12/01/2026“
    static func numericDateYear(_ d: Date) -> String { formatter("ddMMyyyy").string(from: d) }
    /// „1. DEZ“ / „DEC 1“
    static func dayMonthShort(_ d: Date) -> String { isGerman ? "\(dayOfMonth(d)). \(monthShort(d))" : "\(monthShort(d)) \(dayOfMonth(d))" }
    /// „DI 01 DEZ“ / „TUE 01 DEC“
    static func compactDate(_ d: Date) -> String { "\(dayShort(d)) \(String(format: "%02d", dayOfMonth(d))) \(monthShort(d))" }
    static func isoWeek(_ d: Date) -> Int { Calendar(identifier: .iso8601).component(.weekOfYear, from: d) }
    /// „KW 49“ / „WK 49“
    static func weekLabel(_ d: Date) -> String { String(localized: "KW \(isoWeek(d))") }

    // MARK: Kalenderraster (Wochenbeginn laut System)

    /// Wochentage (1 = Sonntag … 7 = Samstag) in Spaltenreihenfolge.
    static var weekdayOrder: [Int] { (0..<7).map { (cal.firstWeekday - 1 + $0) % 7 + 1 } }
    static var weekdayHeader: [String] { weekdayOrder.map { symbols.veryShortStandaloneWeekdaySymbols[$0 - 1] } }
    static func isWeekend(column: Int) -> Bool { [1, 7].contains(weekdayOrder[column]) }

    /// Monatsraster. `nil` = leeres Feld.
    static func monthGrid(_ d: Date) -> [[Int?]] {
        guard let first = cal.date(from: cal.dateComponents([.year, .month], from: d)),
              let count = cal.range(of: .day, in: .month, for: d)?.count else { return [] }
        let offset = (cal.component(.weekday, from: first) - cal.firstWeekday + 7) % 7
        var cells: [Int?] = Array(repeating: nil, count: offset) + (1...count).map { Optional($0) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    // MARK: Wortuhr

    /// Vorsatz, Stundenwort, Nachsatz – „Es ist kurz nach *halb drei*.“ / „It's just after *half past two*.“
    static func words(_ d: Date) -> (lead: String, hour: String, tail: String) {
        isGerman ? wordsDE(d) : wordsEN(d)
    }

    private static func rounded(_ d: Date) -> (r: Int, diff: Int, h: Int, next: Int) {
        let m = minute(d)
        let r = Int((Double(m) / 5).rounded()) * 5
        let h = hour(d) % 12
        return (r, m - r, h, (h + 1) % 12)
    }

    private static func capitalized(_ lead: String, _ hour: String) -> (String, String) {
        if lead.isEmpty { return ("", hour.prefix(1).uppercased() + hour.dropFirst()) }
        return (lead.prefix(1).uppercased() + lead.dropFirst(), hour)
    }

    private static func wordsDE(_ d: Date) -> (lead: String, hour: String, tail: String) {
        let words = ["zwölf", "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf"]
        let (r, diff, h, next) = rounded(d)
        func w(_ i: Int, uhr: Bool = false) -> String { uhr && i == 1 ? "ein" : words[i] }
        var pre = "", hw = "", tail = ""
        switch r {
        case 0: hw = w(h, uhr: true); tail = " Uhr"
        case 5: pre = "fünf nach "; hw = w(h)
        case 10: pre = "zehn nach "; hw = w(h)
        case 15: pre = "Viertel nach "; hw = w(h)
        case 20: pre = "zwanzig nach "; hw = w(h)
        case 25: pre = "fünf vor halb "; hw = w(next)
        case 30: pre = "halb "; hw = w(next)
        case 35: pre = "fünf nach halb "; hw = w(next)
        case 40: pre = "zwanzig vor "; hw = w(next)
        case 45: pre = "Viertel vor "; hw = w(next)
        case 50: pre = "zehn vor "; hw = w(next)
        case 55: pre = "fünf vor "; hw = w(next)
        default: hw = w(next, uhr: true); tail = " Uhr"
        }
        let lead = diff < 0 ? "gleich " : diff > 0 ? (r % 30 == 0 ? "kurz nach " : "etwa ") : ""
        let (a, b) = capitalized(lead + pre, hw)
        return (a, b, tail + ".")
    }

    private static func wordsEN(_ d: Date) -> (lead: String, hour: String, tail: String) {
        let words = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]
        let (r, diff, h, next) = rounded(d)
        var pre = "", hw = "", tail = ""
        switch r {
        case 0: hw = words[h]; tail = " o'clock"
        case 5: pre = "five past "; hw = words[h]
        case 10: pre = "ten past "; hw = words[h]
        case 15: pre = "quarter past "; hw = words[h]
        case 20: pre = "twenty past "; hw = words[h]
        case 25: pre = "twenty-five past "; hw = words[h]
        case 30: pre = "half past "; hw = words[h]
        case 35: pre = "twenty-five to "; hw = words[next]
        case 40: pre = "twenty to "; hw = words[next]
        case 45: pre = "quarter to "; hw = words[next]
        case 50: pre = "ten to "; hw = words[next]
        case 55: pre = "five to "; hw = words[next]
        default: hw = words[next]; tail = " o'clock"
        }
        let lead = diff < 0 ? "almost " : diff > 0 ? (r % 30 == 0 ? "just after " : "about ") : ""
        let (a, b) = capitalized(lead + pre, hw)
        return (a, b, tail + ".")
    }

    // MARK: Fortschritt & Timeline

    /// Fortschritt von Tag, Woche (ab Wochenbeginn), Monat und Jahr (0…1).
    static func progress(_ d: Date) -> (day: Double, week: Double, month: Double, year: Double) {
        let c = cal
        let day = d.timeIntervalSince(c.startOfDay(for: d)) / 86_400
        let weekdayIndex = Double((c.component(.weekday, from: d) - c.firstWeekday + 7) % 7)
        let daysInMonth = Double(c.range(of: .day, in: .month, for: d)?.count ?? 30)
        let daysInYear = Double(c.range(of: .day, in: .year, for: d)?.count ?? 365)
        let dayOfYear = Double((c.ordinality(of: .day, in: .year, for: d) ?? 1) - 1)
        return (day, (weekdayIndex + day) / 7, (Double(dayOfMonth(d) - 1) + day) / daysInMonth, (dayOfYear + day) / daysInYear)
    }

    /// Einträge für jede volle Minute ab jetzt.
    static func minuteDates(count: Int, from now: Date = .now) -> [Date] {
        let start = cal.dateInterval(of: .minute, for: now)?.start ?? now
        return (0..<count).map { start.addingTimeInterval(Double($0) * 60) }
    }
}
