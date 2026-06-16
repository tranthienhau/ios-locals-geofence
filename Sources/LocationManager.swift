import Foundation
import CoreLocation
import UserNotifications
import SwiftData
import Observation

/// Owns all Core Location + geofencing + notification logic.
///
/// Strategy for Apple's 20-region monitoring limit:
/// iOS only allows an app to monitor 20 `CLCircularRegion`s at once. We keep a
/// SwiftData store of every saved Place, but only ever *register* the 20 closest
/// to the user's current location. On every significant location change we
/// re-rank all places by distance and swap the monitored set. Each region uses a
/// 100m radius. On `didEnterRegion` we check a per-place cooldown flag so the
/// "say hi" notification fires only once per visit; the flag resets on exit.
@MainActor
@Observable
final class LocationManager: NSObject {
    static let maxRegions = 20
    static let regionRadius: CLLocationDistance = 100

    private let manager = CLLocationManager()
    private var modelContext: ModelContext?

    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var currentLocation: CLLocation?
    /// Place ids currently inside-region (drives the "Nearby now" UI section).
    var nearbyPlaceIDs: Set<PersistentIdentifier> = []

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = false
        authorizationStatus = manager.authorizationStatus
    }

    func attach(_ context: ModelContext) {
        modelContext = context
    }

    func requestAuthorization() {
        manager.requestAlwaysAuthorization()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func start() {
        manager.startMonitoringSignificantLocationChanges()
        manager.startUpdatingLocation()
        refreshMonitoredRegions()
    }

    // MARK: - Region management (20 closest)

    private func allPlaces() -> [Place] {
        guard let modelContext else { return [] }
        return (try? modelContext.fetch(FetchDescriptor<Place>())) ?? []
    }

    /// Re-rank all places by distance and monitor only the 20 closest.
    func refreshMonitoredRegions() {
        let places = allPlaces()
        let origin = currentLocation
        let ranked: [Place]
        if let origin {
            ranked = places.sorted { $0.clLocation.distance(from: origin) < $1.clLocation.distance(from: origin) }
        } else {
            ranked = places
        }
        let closest = Array(ranked.prefix(Self.maxRegions))
        let keepIDs = Set(closest.map { regionID(for: $0) })

        // Stop monitoring regions no longer in the closest set.
        for region in manager.monitoredRegions where !keepIDs.contains(region.identifier) {
            manager.stopMonitoring(for: region)
        }
        // Start monitoring the closest set.
        let monitoredIDs = Set(manager.monitoredRegions.map(\.identifier))
        for place in closest {
            let id = regionID(for: place)
            guard !monitoredIDs.contains(id) else { continue }
            let region = CLCircularRegion(center: place.coordinate, radius: Self.regionRadius, identifier: id)
            region.notifyOnEntry = true
            region.notifyOnExit = true
            manager.startMonitoring(for: region)
        }
    }

    private func regionID(for place: Place) -> String {
        "place-\(place.persistentModelID.hashValue)"
    }

    private func place(forRegionID id: String) -> Place? {
        allPlaces().first { regionID(for: $0) == id }
    }

    // MARK: - Nearby evaluation (proximity, used for UI + simulator demo)

    /// Recompute which places are within the geofence radius of the current
    /// location and update the "Nearby now" set. Also drives notifications when
    /// invoked from the debug "Simulate arrival" action.
    func evaluateNearby(simulateNotification: Bool = false) {
        guard let origin = currentLocation else { return }
        var nearby: Set<PersistentIdentifier> = []
        for place in allPlaces() {
            let distance = place.clLocation.distance(from: origin)
            if distance <= Self.regionRadius {
                nearby.insert(place.persistentModelID)
                if simulateNotification {
                    handleEntry(for: place)
                }
            } else {
                // Left the region -> reset cooldown so a future visit re-notifies.
                if place.notifiedThisVisit {
                    place.notifiedThisVisit = false
                }
            }
        }
        if nearby != nearbyPlaceIDs {
            nearbyPlaceIDs = nearby
        }
    }

    /// Demo helper: pretend the user is standing at the first seeded place so the
    /// "Nearby now" UI and the say-hi notification can be exercised on a plain
    /// simulator without driving real GPS.
    func forceNearbyDemo() {
        let places = allPlaces()
        guard let first = places.min(by: { $0.name < $1.name }) ?? places.first else { return }
        // Reset the cooldown so the demo always re-fires the say-hi notification.
        first.notifiedThisVisit = false
        currentLocation = first.clLocation
        evaluateNearby(simulateNotification: true)
    }

    // MARK: - Notification on entry (with per-visit cooldown)

    private func handleEntry(for place: Place) {
        guard !place.notifiedThisVisit else { return }
        place.notifiedThisVisit = true
        place.lastVisitedAt = .now
        try? modelContext?.save()
        sendSayHiNotification(for: place)
    }

    private func sendSayHiNotification(for place: Place) {
        let names = place.people.map(\.firstName)
        let namePhrase: String
        switch names.count {
        case 0: namePhrase = "your regulars"
        case 1: namePhrase = names[0]
        case 2: namePhrase = "\(names[0]) and \(names[1])"
        default: namePhrase = "\(names[0]), \(names[1]) and others"
        }

        let content = UNMutableNotificationContent()
        content.title = "Say hi to your regulars"
        content.body = "You're near \(place.name) - say hi to \(namePhrase)."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "visit-\(place.persistentModelID.hashValue)-\(Date().timeIntervalSince1970)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        UNUserNotificationCenter.current().add(request)
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        Task { @MainActor in
            self.authorizationStatus = status
            if status == .authorizedAlways || status == .authorizedWhenInUse {
                self.start()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.currentLocation = loc
            self.refreshMonitoredRegions()
            self.evaluateNearby()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        Task { @MainActor in
            if let place = self.place(forRegionID: region.identifier) {
                self.handleEntry(for: place)
                self.nearbyPlaceIDs.insert(place.persistentModelID)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        Task { @MainActor in
            if let place = self.place(forRegionID: region.identifier) {
                place.notifiedThisVisit = false
                self.nearbyPlaceIDs.remove(place.persistentModelID)
                try? self.modelContext?.save()
            }
        }
    }
}
