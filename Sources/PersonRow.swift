import SwiftUI

struct PersonRow: View {
    let person: Person
    var showPlace: Bool = true
    var distanceText: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Avatar(person: person)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(person.firstName)
                        .font(.headline)
                    if let role = person.role, let r = PersonRole(rawValue: role) {
                        Label(r.label, systemImage: r.symbol)
                            .font(.caption2)
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(.secondary)
                    }
                }
                if showPlace, let place = person.place {
                    Text(place.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let note = person.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if let distanceText {
                Text(distanceText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 2)
    }
}

struct Avatar: View {
    let person: Person

    var body: some View {
        ZStack {
            Circle()
                .fill(AvatarColor.color(person.avatarColor).gradient)
                .frame(width: 44, height: 44)
            Text(String(person.firstName.prefix(1)).uppercased())
                .font(.title3.bold())
                .foregroundStyle(.white)
        }
    }
}
