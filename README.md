# iGPS

Milestone 1 is a SwiftUI diagnostic for an iPhone. It compares the Core Location
fixes received by iGPS with a fixed Brooklyn test point. Xcode or Simulator
supplies the test location. Launching iGPS does not change any location.

## Run locally

1. Open `iGPS.xcodeproj` in Xcode and select the shared **iGPS** scheme.
2. Select an iOS 17+ simulator, or choose your paired iPhone and select your
   development team in **Signing & Capabilities**. Alternatively, put
   `DEVELOPMENT_TEAM = yourTeamID` in the ignored `Local.xcconfig` at the
   project root. The test bundle ID is
   `com.melv223.igps.probe`. There are no third-party dependencies.
3. Run, tap **Start check** and allow location access while using the app.
   Precise Location helps distinguish the 100 m test area.
4. Follow the [test protocol](docs/milestone-1.md). The scheme has no automatic
   location override. **Stop check** stops observation only. Clear any external
   location simulation separately.

The app keeps aggregate times, counts and accuracy in memory for one session.
A new check or process exit discards the previous results. It does not save
coordinates, send them to a server or access the Find My account. Background
location checks consume battery. End checks when testing is complete.

## Test the session logic on a Mac

Run from the project root with Xcode selected.

```sh
mkdir -p .build
swiftc -module-cache-path "$PWD/.build/swift-modules" iGPS/Session.swift Tests/main.swift -o .build/check
.build/check
```

The checks exercise the same session model as the app, including rejection of
cached and out-of-order fixes, accuracy boundaries, background delivery and
the GPX coordinates. They do not require an Apple account or location access.
