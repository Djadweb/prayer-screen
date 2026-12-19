import Foundation
import AppKit
import ServiceManagement

struct LaunchOptions {
    var preview = false
    var showOverlay = false
    var openMenu = false
    var printTimes = false
    var loginRegister = false
    var loginStatus = false
    var loginUnregister = false

    init(arguments: [String]) {
        preview = arguments.contains("--preview")
        showOverlay = arguments.contains("--show-overlay")
        openMenu = arguments.contains("--open-menu")
        printTimes = arguments.contains("--print-times")
        loginRegister = arguments.contains("--login-register")
        loginStatus = arguments.contains("--login-status")
        loginUnregister = arguments.contains("--login-unregister")
    }
}

enum Formatters {
    static func time(_ date: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    static func countdown(to date: Date, from now: Date = Date()) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now)))
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        if hours > 0 {
            return "in \(hours)h \(minutes)m"
        }
        return "in \(minutes)m"
    }
}

/// Debug-only clock override used to test the catch-up checklist.
/// Example: launch with `-PSSimulatedTime 16:00`.
enum DebugClock {
    static var simulatedTime: Date? {
        guard let raw = UserDefaults.standard.string(forKey: "PSSimulatedTime") else { return nil }
        let parts = raw.split(separator: ":")
        guard parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]) else { return nil }
        return date(hour: hour, minute: minute)
    }

    static var now: Date { simulatedTime ?? Date() }

    static func date(hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? Date()
    }
}

enum PrayerCLI {
    static func printTimes() {
        let settings = SettingsStore.shared
        let location = settings.resolvedLocation
            ?? ResolvedLocation(latitude: 36.7538,
                                longitude: 3.0588,
                                timeZone: TimeZone(identifier: "Africa/Algiers") ?? .current,
                                label: "Algiers (fallback)")

        let now = Date()
        let times = PrayerTimes.times(on: now,
                                      latitude: location.latitude,
                                      longitude: location.longitude,
                                      timeZone: location.timeZone,
                                      method: settings.method)
        print("PrayerScreen · \(location.label) · \(String(format: "%.4f", location.latitude)), \(String(format: "%.4f", location.longitude)) · \(settings.method.shortName)")
        for prayer in Prayer.ordered {
            if let time = times[prayer] {
                let padded = prayer.englishName.padding(toLength: 8, withPad: " ", startingAt: 0)
                print("  \(padded) \(prayer.arabicName)  \(Formatters.time(time, in: location.timeZone))")
            }
        }

        var next: (Prayer, Date)?
        for prayer in Prayer.ordered {
            if let time = times[prayer], time > now {
                next = (prayer, time)
                break
            }
        }
        if next == nil {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = location.timeZone
            if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) {
                let tomorrowTimes = PrayerTimes.times(on: tomorrow,
                                                      latitude: location.latitude,
                                                      longitude: location.longitude,
                                                      timeZone: location.timeZone,
                                                      method: settings.method)
                if let fajr = tomorrowTimes[.fajr] { next = (.fajr, fajr) }
            }
        }
        if let next {
            print("Next: \(next.0.englishName) at \(Formatters.time(next.1, in: location.timeZone)) (\(Formatters.countdown(to: next.1, from: now)))")
        }
        print("Now: \(Formatters.time(now, in: location.timeZone))")
    }

    static func handleLoginOptions(_ options: LaunchOptions) {
        do {
            if options.loginRegister {
                try LaunchAtLogin.set(enabled: true)
                print("login item register: ok")
            }
            if options.loginUnregister {
                try LaunchAtLogin.set(enabled: false)
                print("login item unregister: ok")
            }
            if options.loginStatus || options.loginRegister || options.loginUnregister {
                print("login item status: \(LaunchAtLogin.statusDescription)")
            }
        } catch {
            print("login item error: \(error.localizedDescription)")
            exit(1)
        }
    }
}
