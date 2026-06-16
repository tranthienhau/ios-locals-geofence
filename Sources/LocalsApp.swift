import SwiftUI
import SwiftData
import UserNotifications

// Presents "say hi" notifications as banners even while the app is in the
// foreground (otherwise iOS suppresses them).
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}

@main
struct LocalsApp: App {
    @State private var locationManager = LocationManager()
    let container: ModelContainer

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        do {
            // CloudKit sync configured: private automatic database. SwiftData
            // mirrors Person/Place to the user's iCloud when an iCloud account
            // and the CloudKit entitlement are available; falls back to a local
            // store otherwise so the POC always runs on a plain simulator.
            let cloudConfig = ModelConfiguration(
                "Locals",
                cloudKitDatabase: .automatic
            )
            container = try ModelContainer(for: Person.self, Place.self, configurations: cloudConfig)
        } catch {
            // Fallback: in-memory-safe local store (no CloudKit) for environments
            // without an iCloud account / entitlement (e.g. CI simulators).
            let localConfig = ModelConfiguration("Locals", cloudKitDatabase: .none)
            container = try! ModelContainer(for: Person.self, Place.self, configurations: localConfig)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(locationManager)
                .task {
                    locationManager.attach(container.mainContext)
                    SeedData.seedIfNeeded(container.mainContext)
                    locationManager.requestAuthorization()
                    // Screenshot/demo helper: force a "nearby" location so the
                    // People list shows the floating "Nearby now" section.
                    if ProcessInfo.processInfo.arguments.contains("-simulateNearby") {
                        locationManager.forceNearbyDemo()
                    }
                }
        }
        .modelContainer(container)
    }
}
