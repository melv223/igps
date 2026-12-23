import Foundation

/// Keep aggregate evidence only. A location fix says nothing about a Find My recipient.
struct Session {
    enum Result: String {
        case waiting = "Waiting for a fix"
        case near = "At the test pin"
        case away = "Outside the test area"
        case uncertain = "Low precision"
        case stale = "No recent fix"
    }

    static let latitude = 40.6782
    static let longitude = -73.9442
    static let freshness: TimeInterval = 30
    let start: Date
    private(set) var lastFix: Date?
    private(set) var lastBackgroundFix: Date?
    private(set) var backgroundResult: Result?
    private(set) var backgroundStart: Date?
    private(set) var backgroundMisses = 0
    private(set) var lastMatch: Date?
    private(set) var backgroundMatches = 0
    private(set) var count = 0
    private(set) var largestGap: TimeInterval = 0
    private(set) var simulated: Bool?
    private(set) var accuracy: Double?
    private var result = Result.waiting

    init(start: Date) { self.start = start }

    mutating func beginBackground(at time: Date) {
        backgroundStart = time
        backgroundResult = nil
        lastBackgroundFix = nil
        backgroundMatches = 0
        backgroundMisses = 0
    }

    func status(at now: Date) -> Result {
        guard let lastFix else { return .waiting }
        guard (0...Self.freshness).contains(now.timeIntervalSince(lastFix)) else { return .stale }
        return result
    }

    mutating func record(time: Date, received: Date, distance: Double,
                         accuracy: Double, simulated: Bool?, backgroundSince: Date?) {
        guard time >= start, time <= received, time > (lastFix ?? .distantPast),
              distance.isFinite, distance >= 0, accuracy.isFinite, accuracy >= 0 else { return }
        largestGap = max(largestGap, time.timeIntervalSince(lastFix ?? start))
        lastFix = time
        count += 1
        self.accuracy = accuracy
        self.simulated = simulated
        // Do not count an accuracy circle that straddles the boundary as a match.
        if distance + accuracy <= 100 {
            result = .near
            lastMatch = time
        } else if distance - accuracy > 100 {
            result = .away
        } else {
            result = .uncertain
        }
        if let backgroundSince, time >= backgroundSince,
           received.timeIntervalSince(time) <= Self.freshness {
            lastBackgroundFix = time
            backgroundResult = result
            if result == .near { backgroundMatches += 1 }
            if result == .away { backgroundMisses += 1 }
        }
    }
}
