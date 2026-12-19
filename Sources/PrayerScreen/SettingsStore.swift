import Foundation
import CoreLocation
import Combine

enum LocationMode: String, CaseIterable, Identifiable {
    case automatic, manual
    var id: String { rawValue }
}

struct City: Identifiable, Hashable {
    let id: String
    let name: String
    let country: String
    let latitude: Double
    let longitude: Double
    let timeZoneID: String

    static let customID = "custom"

    static let all: [City] = [
        City(id: "dz-algiers", name: "Algiers", country: "Algeria", latitude: 36.7538, longitude: 3.0588, timeZoneID: "Africa/Algiers"),
        City(id: "dz-oran", name: "Oran", country: "Algeria", latitude: 35.6971, longitude: -0.6308, timeZoneID: "Africa/Algiers"),
        City(id: "dz-constantine", name: "Constantine", country: "Algeria", latitude: 36.3650, longitude: 6.6147, timeZoneID: "Africa/Algiers"),
        City(id: "dz-annaba", name: "Annaba", country: "Algeria", latitude: 36.9000, longitude: 7.7667, timeZoneID: "Africa/Algiers"),
        City(id: "dz-setif", name: "Sétif", country: "Algeria", latitude: 36.1911, longitude: 5.4137, timeZoneID: "Africa/Algiers"),
        City(id: "dz-tlemcen", name: "Tlemcen", country: "Algeria", latitude: 34.8828, longitude: -1.3167, timeZoneID: "Africa/Algiers"),
        City(id: "ma-casablanca", name: "Casablanca", country: "Morocco", latitude: 33.5731, longitude: -7.5898, timeZoneID: "Africa/Casablanca"),
        City(id: "tn-tunis", name: "Tunis", country: "Tunisia", latitude: 36.8065, longitude: 10.1815, timeZoneID: "Africa/Tunis"),
        City(id: "eg-cairo", name: "Cairo", country: "Egypt", latitude: 30.0444, longitude: 31.2357, timeZoneID: "Africa/Cairo"),
        City(id: "sa-mecca", name: "Makkah", country: "Saudi Arabia", latitude: 21.3891, longitude: 39.8579, timeZoneID: "Asia/Riyadh"),
        City(id: "sa-medina", name: "Madinah", country: "Saudi Arabia", latitude: 24.5247, longitude: 39.5692, timeZoneID: "Asia/Riyadh"),
        City(id: "ae-dubai", name: "Dubai", country: "UAE", latitude: 25.2048, longitude: 55.2708, timeZoneID: "Asia/Dubai"),
        City(id: "tr-istanbul", name: "Istanbul", country: "Türkiye", latitude: 41.0082, longitude: 28.9784, timeZoneID: "Europe/Istanbul"),
        City(id: "fr-paris", name: "Paris", country: "France", latitude: 48.8566, longitude: 2.3522, timeZoneID: "Europe/Paris"),
        City(id: "fr-marseille", name: "Marseille", country: "France", latitude: 43.2965, longitude: 5.3698, timeZoneID: "Europe/Paris"),
        City(id: "gb-london", name: "London", country: "United Kingdom", latitude: 51.5072, longitude: -0.1276, timeZoneID: "Europe/London"),
        City(id: "es-madrid", name: "Madrid", country: "Spain", latitude: 40.4168, longitude: -3.7038, timeZoneID: "Europe/Madrid"),
        City(id: "be-brussels", name: "Brussels", country: "Belgium", latitude: 50.8476, longitude: 4.3572, timeZoneID: "Europe/Brussels"),
        City(id: "de-berlin", name: "Berlin", country: "Germany", latitude: 52.5200, longitude: 13.4050, timeZoneID: "Europe/Berlin"),
        City(id: "it-milan", name: "Milan", country: "Italy", latitude: 45.4642, longitude: 9.1900, timeZoneID: "Europe/Rome"),
        City(id: "us-newyork", name: "New York", country: "United States", latitude: 40.7128, longitude: -74.0060, timeZoneID: "America/New_York"),
        City(id: "us-sanfrancisco", name: "San Francisco", country: "United States", latitude: 37.7749, longitude: -122.4194, timeZoneID: "America/Los_Angeles"),
        City(id: "ca-toronto", name: "Toronto", country: "Canada", latitude: 43.6532, longitude: -79.3832, timeZoneID: "America/Toronto"),
        City(id: "in-delhi", name: "Delhi", country: "India", latitude: 28.6139, longitude: 77.2090, timeZoneID: "Asia/Kolkata"),
        City(id: "pk-karachi", name: "Karachi", country: "Pakistan", latitude: 24.8607, longitude: 67.0011, timeZoneID: "Asia/Karachi"),
        City(id: "bd-dhaka", name: "Dhaka", country: "Bangladesh", latitude: 23.8103, longitude: 90.4125, timeZoneID: "Asia/Dhaka"),
        City(id: "id-jakarta", name: "Jakarta", country: "Indonesia", latitude: -6.2088, longitude: 106.8456, timeZoneID: "Asia/Jakarta"),
        City(id: "my-kualalumpur", name: "Kuala Lumpur", country: "Malaysia", latitude: 3.1390, longitude: 101.6869, timeZoneID: "Asia/Kuala_Lumpur"),
        City(id: "sn-dakar", name: "Dakar", country: "Senegal", latitude: 14.7167, longitude: -17.4677, timeZoneID: "Africa/Dakar"),
        City(id: "ng-lagos", name: "Lagos", country: "Nigeria", latitude: 6.5244, longitude: 3.3792, timeZoneID: "Africa/Lagos"),
        City(id: "za-cape-town", name: "Cape Town", country: "South Africa", latitude: -33.9249, longitude: 18.4241, timeZoneID: "Africa/Johannesburg"),
        City(id: "au-sydney", name: "Sydney", country: "Australia", latitude: -33.8688, longitude: 151.2093, timeZoneID: "Australia/Sydney"),
        City(id: "jp-tokyo", name: "Tokyo", country: "Japan", latitude: 35.6762, longitude: 139.6503, timeZoneID: "Asia/Tokyo")
    ]

    static func find(_ id: String) -> City? {
        all.first { $0.id == id }
    }
}

struct ResolvedLocation {
    let latitude: Double
    let longitude: Double
    let timeZone: TimeZone
    let label: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    private enum Key {
        static let locationMode = "locationMode"
        static let manualCityID = "manualCityID"
        static let customLatitude = "customLatitude"
        static let customLongitude = "customLongitude"
        static let method = "calculationMethod"
        static let launchAtLogin = "launchAtLogin"
    }

    private let defaults = UserDefaults.standard

    @Published var locationMode: LocationMode {
        didSet { defaults.set(locationMode.rawValue, forKey: Key.locationMode) }
    }
    @Published var manualCityID: String {
        didSet { defaults.set(manualCityID, forKey: Key.manualCityID) }
    }
    @Published var customLatitude: Double {
        didSet { defaults.set(customLatitude, forKey: Key.customLatitude) }
    }
    @Published var customLongitude: Double {
        didSet { defaults.set(customLongitude, forKey: Key.customLongitude) }
    }
    @Published var method: CalculationMethod {
        didSet { defaults.set(method.rawValue, forKey: Key.method) }
    }
    @Published var launchAtLogin: Bool {
        didSet { defaults.set(launchAtLogin, forKey: Key.launchAtLogin) }
    }

    /// Latest fix from CoreLocation, fed by LocationService.
    @Published var automaticLocation: CLLocation?

    private init() {
        locationMode = LocationMode(rawValue: defaults.string(forKey: Key.locationMode) ?? "") ?? .automatic
        manualCityID = defaults.string(forKey: Key.manualCityID) ?? "dz-algiers"
        customLatitude = defaults.object(forKey: Key.customLatitude) as? Double ?? 36.7538
        customLongitude = defaults.object(forKey: Key.customLongitude) as? Double ?? 3.0588
        method = CalculationMethod(rawValue: defaults.string(forKey: Key.method) ?? "") ?? .muslimWorldLeague
        launchAtLogin = defaults.object(forKey: Key.launchAtLogin) as? Bool ?? true
    }

    var resolvedLocation: ResolvedLocation? {
        switch locationMode {
        case .automatic:
            guard let location = automaticLocation else { return nil }
            return ResolvedLocation(latitude: location.coordinate.latitude,
                                    longitude: location.coordinate.longitude,
                                    timeZone: .current,
                                    label: "My location")
        case .manual:
            if manualCityID == City.customID {
                return ResolvedLocation(latitude: customLatitude,
                                        longitude: customLongitude,
                                        timeZone: .current,
                                        label: "Custom coordinates")
            }
            if let city = City.find(manualCityID), let zone = TimeZone(identifier: city.timeZoneID) {
                return ResolvedLocation(latitude: city.latitude,
                                        longitude: city.longitude,
                                        timeZone: zone,
                                        label: "\(city.name), \(city.country)")
            }
            return nil
        }
    }

    func times(on date: Date) -> [Prayer: Date] {
        guard let location = resolvedLocation else { return [:] }
        return PrayerTimes.times(on: date,
                                 latitude: location.latitude,
                                 longitude: location.longitude,
                                 timeZone: location.timeZone,
                                 method: method)
    }
}
