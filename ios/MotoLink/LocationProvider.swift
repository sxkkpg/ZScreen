import Foundation
import CoreLocation
import UIKit
import EasyConnKit

final class LocationProvider: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var last: CLLocation?
    private var lastMovingAt: Date?
    private var rideTime: TimeInterval = 0
    private var filter = SpeedFilter()
    private var staleTimer: Timer?
    private(set) var snapshot = DashSnapshot()
    var onUpdate: ((DashSnapshot) -> Void)?
    var onAuthorization: ((Bool) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .automotiveNavigation
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.pausesLocationUpdatesAutomatically = false
        UIDevice.current.isBatteryMonitoringEnabled = true
    }

    var authorized: Bool {
        [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus)
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func start(background: Bool) {
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
        if background && authorized {
            manager.allowsBackgroundLocationUpdates = true
            manager.showsBackgroundLocationIndicator = true
        }
        manager.startUpdatingLocation()
        let center = NotificationCenter.default
        center.removeObserver(self, name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        center.removeObserver(self, name: UIDevice.batteryStateDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(batteryChanged), name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(batteryChanged), name: UIDevice.batteryStateDidChangeNotification, object: nil)
        batteryChanged()
        startStaleTimer()
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        NotificationCenter.default.removeObserver(self, name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: UIDevice.batteryStateDidChangeNotification, object: nil)
        staleTimer?.invalidate()
        staleTimer = nil
    }

    var coordinate: CLLocationCoordinate2D? { last?.coordinate }

    func resetTrip() {
        snapshot.tripKm = 0
        snapshot.maxKmh = 0
        snapshot.rideSeconds = 0
        rideTime = 0
        lastMovingAt = nil
        onUpdate?(snapshot)
    }

    private func startStaleTimer() {
        staleTimer?.invalidate()
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self, self.filter.expire(now: Date()) else { return }
            self.snapshot.speedKmh = 0
            self.onUpdate?(self.snapshot)
        }
        RunLoop.main.add(t, forMode: .common)
        staleTimer = t
    }

    @objc private func batteryChanged() {
        let level = UIDevice.current.batteryLevel
        snapshot.battery = level < 0 ? -1 : Int((level * 100).rounded())
        let state = UIDevice.current.batteryState
        snapshot.charging = state == .charging || state == .full
        onUpdate?(snapshot)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onAuthorization?(authorized)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for loc in locations where loc.horizontalAccuracy >= 0 && loc.horizontalAccuracy < 50 {
            guard loc.timestamp.timeIntervalSinceNow > -5 else { continue }
            snapshot.hasFix = true
            let kmh = filter.update(speed: loc.speed, accuracy: loc.speedAccuracy, at: Date())
            snapshot.speedKmh = kmh
            let now = Date()
            if kmh > 0 {
                if let prev = lastMovingAt { rideTime += min(now.timeIntervalSince(prev), 5) }
                lastMovingAt = now
            } else {
                lastMovingAt = nil
            }
            snapshot.rideSeconds = Int(rideTime)
            if loc.verticalAccuracy > 0 && loc.verticalAccuracy < 30 { snapshot.altitude = loc.altitude }
            snapshot.maxKmh = max(snapshot.maxKmh, kmh)
            if loc.course >= 0 && kmh >= 5 { snapshot.heading = loc.course }
            if let last, kmh > 0 {
                let d = loc.distance(from: last)
                if d < 500 { snapshot.tripKm += d / 1000 }
            }
            last = loc
        }
        onUpdate?(snapshot)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        snapshot.hasFix = false
        snapshot.speedKmh = 0
        onUpdate?(snapshot)
    }
}
