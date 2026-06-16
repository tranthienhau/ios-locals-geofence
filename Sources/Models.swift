import Foundation
import SwiftData
import CoreLocation

// MARK: - SwiftData Models

@Model
final class Place {
    var name: String
    var latitude: Double
    var longitude: Double
    var address: String?
    var lastVisitedAt: Date?
    // Cooldown flag: when true a notification has already fired for the
    // current visit and must not fire again until the user leaves and returns.
    var notifiedThisVisit: Bool

    @Relationship(deleteRule: .cascade, inverse: \Person.place)
    var people: [Person] = []

    init(
        name: String,
        latitude: Double,
        longitude: Double,
        address: String? = nil,
        lastVisitedAt: Date? = nil,
        notifiedThisVisit: Bool = false
    ) {
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
        self.lastVisitedAt = lastVisitedAt
        self.notifiedThisVisit = notifiedThisVisit
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var clLocation: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }
}

@Model
final class Person {
    var firstName: String
    var role: String?
    var note: String?
    var avatarColor: String
    var createdAt: Date
    var place: Place?

    init(
        firstName: String,
        role: String? = nil,
        note: String? = nil,
        avatarColor: String = "blue",
        createdAt: Date = .now,
        place: Place? = nil
    ) {
        self.firstName = firstName
        self.role = role
        self.note = note
        self.avatarColor = avatarColor
        self.createdAt = createdAt
        self.place = place
    }
}

// MARK: - Role helper

enum PersonRole: String, CaseIterable, Identifiable {
    case barista
    case waiter
    case clerk
    case other

    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .barista: return "cup.and.saucer.fill"
        case .waiter: return "fork.knife"
        case .clerk: return "bag.fill"
        case .other: return "person.fill"
        }
    }
}
