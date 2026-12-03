import Foundation
import CoreLocation

/// Liefert den aktuellen Standort für neue Sichtungen.
@MainActor
final class Standort: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var letzterOrt: CLLocation?
    @Published var status: CLAuthorizationStatus

    private let manager: CLLocationManager

    override init() {
        let m = CLLocationManager()
        manager = m
        status = m.authorizationStatus
        super.init()
        m.delegate = self
        m.desiredAccuracy = kCLLocationAccuracyBest
    }

    func start() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        manager.startUpdatingLocation()
    }

    var erlaubt: Bool {
        status == .authorizedWhenInUse || status == .authorizedAlways
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let ort = locations.last else { return }
        Task { @MainActor in self.letzterOrt = ort }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let neu = manager.authorizationStatus
        Task { @MainActor in
            self.status = neu
            if self.erlaubt { self.manager.startUpdatingLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
