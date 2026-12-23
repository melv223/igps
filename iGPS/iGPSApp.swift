import CoreLocation
import SwiftUI

@main
struct IGPSApp: App {
    var body: some Scene {
        WindowGroup { CheckView() }
    }
}

final class Monitor: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let pin = CLLocation(latitude: Session.latitude, longitude: Session.longitude)
    private var backgroundSince: Date?
    @Published private(set) var session: Session?
    @Published private(set) var running = false
    @Published private(set) var message: String?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.showsBackgroundLocationIndicator = true
    }

    func start() {
        session = Session(start: Date())
        running = true
        message = nil
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            locationManagerDidChangeAuthorization(manager)
        }
    }

    func stop() {
        running = false
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        backgroundSince = nil
        message = nil
    }

    func sceneChanged(_ phase: ScenePhase) {
        if phase == .background && running {
            let now = Date()
            backgroundSince = now
            session?.beginBackground(at: now)
        } else {
            backgroundSince = nil
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard running else { return }
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.allowsBackgroundLocationUpdates = true
            manager.startUpdatingLocation()
        case .notDetermined: break
        default:
            stop()
            message = "Enable Location Services and allow iGPS to use your location while using the app in Settings."
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard running else { return }
        let now = Date()
        for fix in locations where CLLocationCoordinate2DIsValid(fix.coordinate) {
            session?.record(time: fix.timestamp, received: now, distance: fix.distance(from: pin),
                            accuracy: fix.horizontalAccuracy, simulated: fix.sourceInformation?.isSimulatedBySoftware,
                            backgroundSince: backgroundSince)
        }
        message = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard running else { return }
        if (error as? CLError)?.code == .locationUnknown {
            message = "Location temporarily unavailable. Waiting for another fix."
        } else {
            stop()
            message = error.localizedDescription
        }
    }
}

struct CheckView: View {
    @StateObject private var monitor = Monitor()
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Brooklyn, NY", systemImage: "mappin.and.ellipse").font(.title2.bold())
                    Text("40.6782, −73.9442  ·  100 m radius").foregroundStyle(.secondary)
                    TimelineView(.periodic(from: .now, by: 1)) { clock in
                        let result = monitor.session?.status(at: clock.date)
                        Text(monitor.running ? (result?.rawValue ?? "Waiting") : "Check stopped")
                            .font(.headline).foregroundStyle(monitor.running && result == .near ? Color.green : .primary)
                    }
                    if let message = monitor.message { Text(message).foregroundStyle(.orange) }
                    Button(monitor.running ? "Stop check" : "Start check") {
                        if monitor.running { monitor.stop() } else { monitor.start() }
                    }
                    .font(.headline)
                } header: {
                    Text("Core Location • This iPhone")
                } footer: {
                    Text("Checks location while open or locked until stopped or interrupted. This button only controls monitoring. Change or clear the test pin in Xcode.")
                }
                if let run = monitor.session {
                    if let start = run.backgroundStart {
                        Section("Latest background interval") {
                            Text(run.backgroundResult?.rawValue ?? "No fresh background fix")
                                .font(.headline)
                            LabeledContent("Began", value: time(start))
                            LabeledContent("Last background fix", value: time(run.lastBackgroundFix))
                            LabeledContent("At pin / outside", value: "\(run.backgroundMatches) / \(run.backgroundMisses)")
                        }.monospacedDigit()
                    }
                    Section("Latest session") {
                        LabeledContent("Started", value: time(run.start))
                        LabeledContent("Last fix", value: time(run.lastFix))
                        LabeledContent("Last pin match", value: time(run.lastMatch))
                        LabeledContent("Simulation flag", value: run.simulated.map { $0 ? "Yes" : "No" } ?? "Unknown")
                        LabeledContent("Accuracy", value: run.accuracy.map { "±\($0.formatted(.number.precision(.fractionLength(0)))) m" } ?? "—")
                        LabeledContent("Fixes", value: "\(run.count)")
                        LabeledContent("Longest gap to a fix", value: "\(Int(run.largestGap)) s")
                    }.monospacedDigit()
                }
                Section("Find My • People") {
                    Text("Unverified. Check the pin and update time on the recipient’s iPhone. A local match cannot confirm sharing.")
                }
            }
            .navigationTitle("iGPS")
            .onChange(of: phase) { _, newPhase in monitor.sceneChanged(newPhase) }
            #if targetEnvironment(simulator)
            .onAppear {
                if ProcessInfo.processInfo.arguments.contains("--check") && monitor.session == nil {
                    monitor.start()
                }
            }
            #endif
        }
    }

    private func time(_ date: Date?) -> String {
        date?.formatted(date: .omitted, time: .standard) ?? "—"
    }
}
