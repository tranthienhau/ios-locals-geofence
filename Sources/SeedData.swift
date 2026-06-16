import Foundation
import SwiftData

// Seeds 5 people across 4 places (San Francisco) so all three screens render
// with content immediately on a fresh simulator.
enum SeedData {
    // A coordinate to drop the simulator on so "Blue Bottle Coffee" registers as
    // nearby (used by the FLOW / debug "Simulate arrival" demo).
    static let demoNearbyCoordinate = (lat: 37.7765, lng: -122.3937) // Blue Bottle

    static func seedIfNeeded(_ context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<Place>())) ?? 0
        guard count == 0 else { return }

        // 1. Blue Bottle Coffee - Maria + Tom (the brief's example)
        let blueBottle = Place(
            name: "Blue Bottle Coffee",
            latitude: 37.7765,
            longitude: -122.3937,
            address: "66 Mint St, San Francisco"
        )
        let maria = Person(firstName: "Maria", role: PersonRole.barista.rawValue,
                           note: "Always recommends the single-origin pour over.",
                           avatarColor: "orange", place: blueBottle)
        let tom = Person(firstName: "Tom", role: PersonRole.barista.rawValue,
                         note: "Latte art guy, big Warriors fan.",
                         avatarColor: "blue", place: blueBottle)

        // 2. Mario's Deli - Sofia
        let deli = Place(
            name: "Mario's Deli",
            latitude: 37.7841,
            longitude: -122.4077,
            address: "120 Geary St, San Francisco"
        )
        let sofia = Person(firstName: "Sofia", role: PersonRole.clerk.rawValue,
                           note: "Knows my usual turkey on rye.",
                           avatarColor: "green", place: deli)

        // 3. Trattoria Rossi - Luca
        let trattoria = Place(
            name: "Trattoria Rossi",
            latitude: 37.7919,
            longitude: -122.4015,
            address: "400 Columbus Ave, San Francisco"
        )
        let luca = Person(firstName: "Luca", role: PersonRole.waiter.rawValue,
                          note: "Saves the corner table on Fridays.",
                          avatarColor: "red", place: trattoria)

        // 4. Ferry Building Market - Aisha
        let market = Place(
            name: "Ferry Building Market",
            latitude: 37.7955,
            longitude: -122.3937,
            address: "1 Ferry Building, San Francisco"
        )
        let aisha = Person(firstName: "Aisha", role: PersonRole.clerk.rawValue,
                           note: "Runs the flower stall by the clock tower.",
                           avatarColor: "purple", place: market)

        for place in [blueBottle, deli, trattoria, market] { context.insert(place) }
        for person in [maria, tom, sofia, luca, aisha] { context.insert(person) }
        try? context.save()
    }
}
