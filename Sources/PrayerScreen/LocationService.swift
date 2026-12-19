import Foundation
import CoreLocation
import Combine

final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationService()

    @Published private(set) var lastLocation: CLLocation?
    @Published private(set) var status: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        status = manager.authorizationStatus
    }

    var isAuthorized: Bool {
        status == .authorizedAlways
    }

    var statusText: String {
        switch status {
        case .notDetermined: return "Location access has not been requested yet."
        case .restricted: return "Location access is restricted on this Mac."
        case .denied: return "Location access denied. Enable it in System Settings › Privacy & Security › Location Services."
        case .authorizedAlways: return "Location access granted."
        @unknown default: return "Unknown location status."
        }
    }

    func request() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways:
            manager.requestLocation()
        default:
            break
        }
    }

    func refresh() {
        if isAuthorized {
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async {
            self.status = manager.authorizationStatus
            if self.isAuthorized {
                manager.requestLocation()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        DispatchQueue.main.async {
            self.lastLocation = location
            SettingsStore.shared.automaticLocation = location
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        NSLog("PrayerScreen: location update failed: \(error.localizedDescription)")
    }
}
