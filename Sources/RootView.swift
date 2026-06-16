import SwiftUI

struct RootView: View {
    // Allows deterministic deep-linking to a tab via a launch argument
    // (e.g. `-startTab people`) for screenshot automation.
    @State private var selection: Int = {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-startTab"), i + 1 < args.count {
            switch args[i + 1] {
            case "people": return 1
            case "add": return 2
            default: return 0
            }
        }
        return 0
    }()

    var body: some View {
        // iOS 17 deployment target: use tabItem (the `Tab` builder API is iOS 18+).
        TabView(selection: $selection) {
            MapScreen()
                .tabItem { Label("Map", systemImage: "map.fill") }
                .tag(0)
            PeopleListScreen()
                .tabItem { Label("People", systemImage: "person.2.fill") }
                .tag(1)
            AddPersonScreen()
                .tabItem { Label("Add", systemImage: "plus.circle.fill") }
                .tag(2)
        }
        .tint(.indigo)
    }
}
