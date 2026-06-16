import SwiftUI
import SwiftData
import CoreLocation

/// Screen 2: scrollable list of all saved people, sorted by proximity. A
/// "Nearby now" section floats to the top when the user is close to a saved
/// place. Search filters by name.
struct PeopleListScreen: View {
    @Environment(LocationManager.self) private var location
    @Query(sort: \Person.firstName) private var people: [Person]
    @State private var search = ""

    private var filtered: [Person] {
        guard !search.isEmpty else { return people }
        return people.filter { $0.firstName.localizedStandardContains(search) }
    }

    /// People whose place is currently inside a geofence ("Nearby now").
    private var nearbyPeople: [Person] {
        filtered.filter { person in
            guard let place = person.place else { return false }
            return location.nearbyPlaceIDs.contains(place.persistentModelID)
        }
    }

    /// All filtered people sorted by distance from the user (proximity sort).
    private var sortedByProximity: [Person] {
        let origin = location.currentLocation
        return filtered.sorted { a, b in
            guard let origin else { return a.firstName < b.firstName }
            let da = a.place?.clLocation.distance(from: origin) ?? .greatestFiniteMagnitude
            let db = b.place?.clLocation.distance(from: origin) ?? .greatestFiniteMagnitude
            return da < db
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !nearbyPeople.isEmpty {
                    Section {
                        ForEach(nearbyPeople) { person in
                            PersonRow(person: person, distanceText: distanceText(for: person))
                        }
                    } header: {
                        Label("Nearby now", systemImage: "location.fill.viewfinder")
                            .foregroundStyle(.indigo)
                    } footer: {
                        Text("You're near a place where these regulars work - say hi!")
                    }
                }

                Section("All regulars") {
                    ForEach(sortedByProximity) { person in
                        PersonRow(person: person, distanceText: distanceText(for: person))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("People")
            .searchable(text: $search, prompt: "Search by name")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Simulate arrival", systemImage: "figure.walk.arrival") {
                        location.evaluateNearby(simulateNotification: true)
                    }
                }
            }
            .overlay {
                if people.isEmpty {
                    ContentUnavailableView("No regulars yet", systemImage: "person.2",
                                           description: Text("Add someone on the Add tab."))
                }
            }
        }
    }

    private func distanceText(for person: Person) -> String? {
        guard let origin = location.currentLocation, let place = person.place else { return nil }
        let meters = place.clLocation.distance(from: origin)
        if meters < 1000 {
            return "\(Int(meters)) m"
        }
        return String(format: "%.1f km", meters / 1000)
    }
}
