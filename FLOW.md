# FLOW - build, run, and regenerate the demo media

Internal notes for rebuilding the app and re-capturing the screenshots / gif / flow diagram. Not referenced from the README.

## 1. Generate the project + build

```bash
# (re)generate the Xcode project from project.yml
xcodegen generate

# build for the simulator
xcodebuild -scheme Locals \
  -destination 'platform=iOS Simulator,name=iPhone 16e' \
  -derivedDataPath build build
```

## 2. Boot the simulator + install + launch

```bash
xcrun simctl boot "iPhone 16e"          # ignore "already booted"
open -a Simulator

APP=build/Build/Products/Debug-iphonesimulator/Locals.app
xcrun simctl install booted "$APP"
xcrun simctl launch booted com.tranthienhau.locals
```

Grant permissions up front so dialogs don't block screenshots:

```bash
xcrun simctl privacy booted grant location-always com.tranthienhau.locals
xcrun simctl privacy booted grant all com.tranthienhau.locals
```

## 3. Set a mock location (Blue Bottle Coffee, a seeded place)

```bash
xcrun simctl location booted set 37.7765,-122.3937
```

## 4. Launch arguments for deterministic screenshots

The app reads launch arguments so each screen can be captured without UI tapping:

| Argument | Effect |
|---|---|
| `-startTab people` / `-startTab add` | open directly on the People / Add tab |
| `-simulateNearby` | force the user's location to the first seeded place, populate the "Nearby now" section, and fire the say-hi notification |
| `-openSheet` | auto-present the Map bottom sheet for the first seeded place |

```bash
B=com.tranthienhau.locals

# 01 - Map with pins
xcrun simctl terminate booted $B; xcrun simctl launch booted $B
xcrun simctl io booted screenshot screenshots/01-map.png

# 02 - People list with "Nearby now"
xcrun simctl terminate booted $B; xcrun simctl launch booted $B -startTab people -simulateNearby
xcrun simctl io booted screenshot screenshots/02-people-list.png

# 03 - Add person (CLGeocoder auto-detects place)
xcrun simctl terminate booted $B; xcrun simctl launch booted $B -startTab add
xcrun simctl io booted screenshot screenshots/03-add-person.png

# 04 - Pin bottom sheet (.presentationDetents)
xcrun simctl terminate booted $B; xcrun simctl launch booted $B -openSheet
xcrun simctl io booted screenshot screenshots/04-pin-bottom-sheet.png

# 05 - Geofence "say hi" notification banner (foreground delegate presents it)
xcrun simctl terminate booted $B; xcrun simctl launch booted $B -simulateNearby
xcrun simctl io booted screenshot screenshots/05-notification.png
```

## 5. Demo gif

Record while driving the screens, then convert with ffmpeg (SIGINT, not SIGKILL, finalizes the .mov):

```bash
xcrun simctl io booted recordVideo --codec h264 screenshots/demo.mov &
# ... relaunch with the args above to walk the screens ...
kill -INT %1     # finalize
ffmpeg -y -i screenshots/demo.mov \
  -vf "fps=12,scale=320:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" \
  -loop 0 screenshots/demo.gif
```

Slideshow fallback (when only one host recording can run at a time):

```bash
ffmpeg -y -framerate 1/1.6 -pattern_type glob -i 'screenshots/0*.png' \
  -vf "scale=320:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" \
  -loop 0 screenshots/demo.gif
```

## 6. Flow diagram

```bash
mmdc -i flow.mmd -o screenshots/flow-diagram.png -b white -w 1400
```

## How the geofencing works

- `LocationManager` (an `@Observable` `@MainActor` class) owns one `CLLocationManager`.
- It requests **Always** authorization and `startMonitoringSignificantLocationChanges()` so it can keep geofences fresh in the background.
- Each saved `Place` becomes a `CLCircularRegion` with a **100m radius**. Because iOS only allows **20 monitored regions**, `refreshMonitoredRegions()` ranks all places by distance from the current location and registers only the **20 closest**, swapping the set on every significant location change.
- On `didEnterRegion` it checks the place's `notifiedThisVisit` cooldown flag in SwiftData; if not yet notified, it posts a `UNUserNotification` ("say hi to ...") and sets the flag. `didExitRegion` clears the flag so the next visit notifies again.
