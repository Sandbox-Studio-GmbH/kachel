import SwiftUI

/// Sonne, Mond und Himmelsfarben – alles lokal berechnet.
enum Astro {
    struct SunTimes: Hashable {
        let rise: Date
        let set: Date
    }

    static let berlin = (lat: 52.52, lon: 13.405)

    /// Sonnenauf- und -untergang (NOAA-Näherung, ±2 min).
    static func sunTimes(lat: Double, lon: Double, on date: Date = .now) -> SunTimes? {
        guard let rise = sunEvent(rising: true, lat: lat, lon: lon, date: date),
              let set = sunEvent(rising: false, lat: lat, lon: lon, date: date) else { return nil }
        return SunTimes(rise: rise, set: set)
    }

    private static func sunEvent(rising: Bool, lat: Double, lon: Double, date: Date) -> Date? {
        let rad = Double.pi / 180
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        let n = Double(cal.ordinality(of: .day, in: .year, for: date) ?? 1)
        let lngHour = lon / 15
        let t = n + ((rising ? 6 : 18) - lngHour) / 24
        let m = 0.9856 * t - 3.289
        var l = m + 1.916 * sin(m * rad) + 0.020 * sin(2 * m * rad) + 282.634
        l = l.truncatingRemainder(dividingBy: 360); if l < 0 { l += 360 }
        var ra = atan(0.91764 * tan(l * rad)) / rad
        ra = ra.truncatingRemainder(dividingBy: 360); if ra < 0 { ra += 360 }
        ra += floor(l / 90) * 90 - floor(ra / 90) * 90
        ra /= 15
        let sinDec = 0.39782 * sin(l * rad)
        let cosDec = cos(asin(sinDec))
        let cosH = (cos(90.833 * rad) - sinDec * sin(lat * rad)) / (cosDec * cos(lat * rad))
        guard cosH >= -1, cosH <= 1 else { return nil }
        let h = (rising ? 360 - acos(cosH) / rad : acos(cosH) / rad) / 15
        var ut = (h + ra - 0.06571 * t - 6.622 - lngHour).truncatingRemainder(dividingBy: 24)
        if ut < 0 { ut += 24 }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        guard let midnightUTC = utc.date(from: comps) else { return nil }
        var result = midnightUTC.addingTimeInterval(ut * 3600)
        // auf den lokalen Kalendertag ziehen
        if cal.startOfDay(for: result) < cal.startOfDay(for: date) { result += 86_400 }
        if cal.startOfDay(for: result) > cal.startOfDay(for: date) { result -= 86_400 }
        return result
    }

    /// Mondphase 0…1 (0 = Neumond, 0,5 = Vollmond).
    static func moonPhase(_ d: Date) -> Double {
        let synodic = 29.530588853
        let ref = Date(timeIntervalSince1970: 947_182_440) // 2000-01-06 18:14 UTC
        var f = (d.timeIntervalSince(ref) / 86_400 / synodic).truncatingRemainder(dividingBy: 1)
        if f < 0 { f += 1 }
        return f
    }

    static func moonIllumination(_ f: Double) -> Double { (1 - cos(2 * .pi * f)) / 2 }

    static func moonName(_ f: Double) -> String {
        L(["Neumond", "Zunehmende Sichel", "Erstes Viertel", "Zunehmender Mond",
           "Vollmond", "Abnehmender Mond", "Letztes Viertel", "Abnehmende Sichel"][Int((f * 8).rounded()) % 8])
    }

    /// Himmelsfarben (oben, unten) für eine Uhrzeit.
    static func skyColors(_ d: Date) -> (Color, Color) {
        let keys: [(Double, UInt32, UInt32)] = [
            (0, 0x0B1026, 0x1B1F4A), (360, 0x1D1F55, 0x3A2A6B), (450, 0x3B3A8A, 0xF08A6B),
            (540, 0x4F8FE8, 0xBFE3FF), (720, 0x3D8BFF, 0xA5D3FF), (870, 0x5C86D6, 0xFFC48A),
            (960, 0x6B4FB8, 0xFF7F5A), (1050, 0x241B55, 0x7A3F8A), (1200, 0x121640, 0x2B2160),
            (1440, 0x0B1026, 0x1B1F4A),
        ]
        let m = Double(TimeText.hour(d) * 60 + TimeText.minute(d))
        var i = 0
        while i < keys.count - 2 && keys[i + 1].0 < m { i += 1 }
        let a = keys[i], b = keys[i + 1]
        let t = (m - a.0) / (b.0 - a.0)
        return (mix(a.1, b.1, t), mix(a.2, b.2, t))
    }

    private static func mix(_ x: UInt32, _ y: UInt32, _ t: Double) -> Color {
        func c(_ s: UInt32) -> Double {
            let p = Double((x >> s) & 0xFF), q = Double((y >> s) & 0xFF)
            return (p + (q - p) * t) / 255
        }
        return Color(.sRGB, red: c(16), green: c(8), blue: c(0))
    }

    /// Nächster Heiligabend (heute zählt mit).
    static func nextChristmasEve(from d: Date = .now) -> Date {
        let cal = Calendar.current
        let y = cal.component(.year, from: d)
        let thisYear = cal.date(from: DateComponents(year: y, month: 12, day: 24))!
        return cal.startOfDay(for: d) <= thisYear ? thisYear : cal.date(from: DateComponents(year: y + 1, month: 12, day: 24))!
    }
}

/// Ortsauflösung mit Cache (Open-Meteo Geocoding).
enum GeoCache {
    static func coordinates(for city: String) async -> (lat: Double, lon: Double)? {
        let key = "geo." + city.lowercased()
        if let a = UserDefaults.standard.array(forKey: key) as? [Double], a.count == 2 { return (a[0], a[1]) }
        guard let r = try? await WeatherService.geocode(city) else { return nil }
        UserDefaults.standard.set([r.lat, r.lon], forKey: key)
        return r
    }
}
