import Foundation

enum Prayer: String, CaseIterable, Identifiable, Codable {
    case fajr, dhuhr, asr, maghrib, isha

    var id: String { rawValue }

    static let ordered: [Prayer] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

    var arabicName: String {
        switch self {
        case .fajr: return "الفجر"
        case .dhuhr: return "الظهر"
        case .asr: return "العصر"
        case .maghrib: return "المغرب"
        case .isha: return "العشاء"
        }
    }

    var englishName: String {
        switch self {
        case .fajr: return "Fajr"
        case .dhuhr: return "Dhuhr"
        case .asr: return "Asr"
        case .maghrib: return "Maghrib"
        case .isha: return "Isha"
        }
    }
}

enum CalculationMethod: String, CaseIterable, Identifiable, Codable {
    case muslimWorldLeague, isna, egyptian, karachi, ummAlQura

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .muslimWorldLeague: return "Muslim World League (18° / 17°)"
        case .isna: return "ISNA (15° / 15°)"
        case .egyptian: return "Egyptian (19.5° / 17.5°)"
        case .karachi: return "Karachi (18° / 18°)"
        case .ummAlQura: return "Umm al-Qura (18.5° / 90 min)"
        }
    }

    var shortName: String {
        switch self {
        case .muslimWorldLeague: return "MWL"
        case .isna: return "ISNA"
        case .egyptian: return "Egypt"
        case .karachi: return "Karachi"
        case .ummAlQura: return "Umm al-Qura"
        }
    }

    var fajrAngle: Double {
        switch self {
        case .muslimWorldLeague: return 18
        case .isna: return 15
        case .egyptian: return 19.5
        case .karachi: return 18
        case .ummAlQura: return 18.5
        }
    }

    var ishaAngle: Double? {
        switch self {
        case .muslimWorldLeague: return 17
        case .isna: return 15
        case .egyptian: return 17.5
        case .karachi: return 18
        case .ummAlQura: return nil
        }
    }

    var ishaIntervalMinutes: Double? {
        switch self {
        case .ummAlQura: return 90
        default: return nil
        }
    }
}

/// Classic solar prayer-time computation (offline, no network).
enum PrayerTimes {
    struct SunPosition {
        let declination: Double
        let equationOfTime: Double
    }

    static func times(on date: Date,
                      latitude: Double,
                      longitude: Double,
                      timeZone: TimeZone,
                      method: CalculationMethod) -> [Prayer: Date] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year, let month = components.month, let day = components.day else {
            return [:]
        }

        let julian = julianDay(year: year, month: month, day: Double(day)) - longitude / (15 * 24)
        let sun = sunPosition(julian)
        let tzHours = Double(timeZone.secondsFromGMT(for: date)) / 3600
        let midDay = fixHour(12 - sun.equationOfTime + tzHours - longitude / 15)
        let startOfDay = calendar.startOfDay(for: date)

        func dateFor(_ hours: Double) -> Date {
            startOfDay.addingTimeInterval(hours * 3600)
        }

        var result: [Prayer: Date] = [:]
        result[.dhuhr] = dateFor(midDay)

        if let angle = hourAngle(altitude: -method.fajrAngle, latitude: latitude, declination: sun.declination) {
            result[.fajr] = dateFor(fixHour(midDay - angle))
        }

        if let angle = hourAngle(altitude: -0.833, latitude: latitude, declination: sun.declination) {
            result[.maghrib] = dateFor(fixHour(midDay + angle))
        }

        // Asr: standard (Shafi'i) shadow length of 1.
        let asrAltitude = rad2deg(atan(1.0 / (1.0 + tan(deg2rad(abs(latitude - sun.declination))))))
        if let angle = hourAngle(altitude: asrAltitude, latitude: latitude, declination: sun.declination) {
            result[.asr] = dateFor(fixHour(midDay + angle))
        }

        if let interval = method.ishaIntervalMinutes, let maghrib = result[.maghrib] {
            result[.isha] = maghrib.addingTimeInterval(interval * 60)
        } else if let ishaAngle = method.ishaAngle,
                  let angle = hourAngle(altitude: -ishaAngle, latitude: latitude, declination: sun.declination) {
            result[.isha] = dateFor(fixHour(midDay + angle))
        }

        return result
    }

    /// Returns the hour angle (in hours) for a given sun altitude (positive = above horizon), or nil at extreme latitudes.
    static func hourAngle(altitude: Double, latitude: Double, declination: Double) -> Double? {
        let cosine = (sin(deg2rad(altitude)) - sin(deg2rad(latitude)) * sin(deg2rad(declination)))
            / (cos(deg2rad(latitude)) * cos(deg2rad(declination)))
        guard !cosine.isNaN, cosine >= -1, cosine <= 1 else { return nil }
        return rad2deg(acos(cosine)) / 15
    }

    static func julianDay(year: Int, month: Int, day: Double) -> Double {
        var y = year
        var m = month
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = floor(Double(y) / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + day + b - 1524.5
    }

    static func sunPosition(_ julianDay: Double) -> SunPosition {
        let d = julianDay - 2451545.0
        let g = fixDegrees(357.529 + 0.98560028 * d)
        let q = fixDegrees(280.459 + 0.98564736 * d)
        let l = fixDegrees(q + 1.915 * sin(deg2rad(g)) + 0.020 * sin(deg2rad(2 * g)))
        let e = 23.439 - 0.00000036 * d
        let rightAscension = rad2deg(atan2(cos(deg2rad(e)) * sin(deg2rad(l)), cos(deg2rad(l)))) / 15
        let equationOfTime = fixHour(q / 15 - fixHour(rightAscension))
        let declination = rad2deg(asin(sin(deg2rad(e)) * sin(deg2rad(l))))
        return SunPosition(declination: declination, equationOfTime: equationOfTime)
    }

    static func deg2rad(_ value: Double) -> Double { value * .pi / 180 }
    static func rad2deg(_ value: Double) -> Double { value * 180 / .pi }

    static func fixDegrees(_ value: Double) -> Double {
        let v = value.truncatingRemainder(dividingBy: 360)
        return v < 0 ? v + 360 : v
    }

    static func fixHour(_ value: Double) -> Double {
        let v = value.truncatingRemainder(dividingBy: 24)
        return v < 0 ? v + 24 : v
    }
}
