import SwiftUI

// Maps the stored `avatarColor` string to a SwiftUI Color so avatars are
// stable and colorful without storing platform colors in SwiftData.
enum AvatarColor {
    static let names = ["blue", "orange", "green", "pink", "purple", "teal", "red", "indigo"]

    static func color(_ name: String) -> Color {
        switch name {
        case "orange": return .orange
        case "green": return .green
        case "pink": return .pink
        case "purple": return .purple
        case "teal": return .teal
        case "red": return .red
        case "indigo": return .indigo
        default: return .blue
        }
    }

    static func random() -> String {
        names.randomElement() ?? "blue"
    }
}
