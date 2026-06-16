# Locals - remember your regulars

**Locals** helps you remember the names of the service workers you see regularly - the baristas, waiters and clerks at the places you go - tied to the physical spot where they work. When you walk near a saved location the app fires a gentle local notification: *"You're near Blue Bottle Coffee - say hi to Maria and Tom."* Warmth and simplicity, a small personal utility.

Native iOS, **no third-party dependencies** - just SwiftUI, MapKit, Core Location, UserNotifications and SwiftData (with CloudKit sync).

## Demo

| Map (pins) | People list (Nearby now) | Add person |
|---|---|---|
| ![Map](screenshots/01-map.png) | ![People](screenshots/02-people-list.png) | ![Add](screenshots/03-add-person.png) |

| Pin bottom sheet | Geofence notification | Walkthrough |
|---|---|---|
| ![Sheet](screenshots/04-pin-bottom-sheet.png) | ![Notification](screenshots/05-notification.png) | ![Demo](screenshots/demo.gif) |

### Flow

![Flow](screenshots/flow-diagram.png)

## What it shows

Exactly three screens, no edit / settings / onboarding / login:

1. **Map** - full-screen Apple Maps (`MapKit`) with a pin at every saved location. Tapping a pin opens a bottom sheet (`.presentationDetents([.medium, .large])`) listing the people at that spot.
2. **People list** - a scrollable list of everyone you've saved, sorted by **proximity** (Core Location distance). A floating **"Nearby now"** section pops to the top when you're inside a saved location's geofence. Search by name.
3. **Add person** - first name, an auto-detected place (current GPS reverse-geocoded with `CLGeocoder`), an optional role tag (barista / waiter / clerk / other), an optional short note, and a one-tap save.

The app ships with seeded mock data (5 regulars across 4 San Francisco places, including Blue Bottle Coffee with Maria + Tom) so all three screens render with content the moment you launch on a fresh simulator.

## Architecture

- **UI - SwiftUI (iOS 17+).** A `TabView` hosts the three screens. Views stay small and composable; shared rows (`PersonRow`, `Avatar`) are extracted. State uses the modern `@Observable` macro (`LocationManager`) injected via `.environment`, `@Query` for SwiftData reads, and `@State` for view-local state.
- **Data - SwiftData + CloudKit.** Two `@Model` types: `Person { firstName, role?, note?, avatarColor, place, createdAt }` and `Place { name, latitude, longitude, address?, people, lastVisitedAt }` with a cascade relationship. The `ModelContainer` is configured with `cloudKitDatabase: .automatic`, so records mirror to the user's private iCloud database when an iCloud account and the CloudKit entitlement are present; it falls back to a local store otherwise so the demo always runs.
- **Location & geofencing - Core Location.** A single `CLLocationManager` requests **Always** authorization and monitors `CLCircularRegion`s with a **100m radius**. It also runs significant-location-change updates so geofences stay current in the background.
- **Notifications - UserNotifications.** On `didEnterRegion` the app sends a `UNUserNotification` whose body is *"You're near [Place] - say hi to [Name1] and [Name2]."* A per-place **cooldown flag** (`notifiedThisVisit`, stored in SwiftData) guarantees the notification fires **once per visit**; the flag resets on `didExitRegion`.

### Handling the 20-region limit

iOS only lets an app monitor **20 regions at once**. Locals keeps every saved place in SwiftData but only ever *registers* the **20 closest** to the user. On every significant location change it re-ranks all places by distance, stops monitoring any region that has dropped out of the closest 20, and starts monitoring any new entrant. This keeps geofencing accurate no matter how many places you save, while staying inside Apple's limit.

## Run

1. Open `Locals.xcodeproj` in Xcode 15+ (the project is generated with [XcodeGen](https://github.com/yonyz/XcodeGen) from `project.yml`; run `xcodegen generate` if you change it).
2. Select an **iOS 17+ simulator** (e.g. iPhone 16e) and press Run.
3. Grant location and notification permission when prompted. The seeded data appears immediately.
4. To exercise geofencing in the simulator, use **Features > Location > Custom Location** (or `xcrun simctl location booted set 37.7765,-122.3937` for Blue Bottle Coffee), or tap **Simulate arrival** on the People tab to force the nearby state and the say-hi notification.
