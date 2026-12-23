import Foundation

let start = Date(timeIntervalSinceReferenceDate: 1000)
var session = Session(start: start)

func sample(_ seconds: TimeInterval, _ distance: Double, _ accuracy: Double,
            delay: TimeInterval = 0, background: TimeInterval? = nil, simulated: Bool? = nil) {
    let time = start.addingTimeInterval(seconds)
    session.record(time: time, received: time.addingTimeInterval(delay),
                   distance: distance, accuracy: accuracy, simulated: simulated,
                   backgroundSince: background.map { start.addingTimeInterval($0) })
}

func status(_ seconds: TimeInterval) -> Session.Result {
    session.status(at: start.addingTimeInterval(seconds))
}

sample(-2, 0, 5)
sample(0, 0, -1)
sample(1, 0, 5, delay: -1)
sample(2, .nan, 1)
precondition(status(2) == .waiting && session.count == 0)
sample(3, 95, 5, simulated: true)
precondition(status(3) == .near && session.simulated == true)
sample(3, 400, 5)
sample(2, 400, 5)
precondition(session.count == 1 && status(33) == .near && status(34) == .stale)
sample(35, 98, 6)
precondition(status(35) == .uncertain && session.simulated == nil)
sample(36, 500, 10, background: 35, simulated: false)
precondition(status(36) == .away && session.backgroundMatches == 0)
precondition(session.lastBackgroundFix == start.addingTimeInterval(36))
sample(37, 25, 5, delay: 40, background: 35)
precondition(status(77) == .stale && session.backgroundMatches == 0)
sample(78, 0, 5, delay: 2, background: 79)
precondition(session.backgroundMatches == 0)
sample(81, 0, 5, background: 79)
precondition(session.lastMatch == start.addingTimeInterval(81))
precondition(session.backgroundMatches == 1 && session.largestGap == 41)
precondition(session.simulated == nil && status(81) == .near)
session.beginBackground(at: start.addingTimeInterval(90))
precondition(session.backgroundResult == nil && session.lastBackgroundFix == nil)
sample(91, 10, 5, background: 90)
sample(92, 3000, 20, background: 90)
sample(93, 10, 5)
precondition(status(93) == .near && session.backgroundResult == .away)
precondition(session.backgroundMatches == 1 && session.backgroundMisses == 1)
session.beginBackground(at: start.addingTimeInterval(94))
precondition(session.backgroundMatches == 0 && session.backgroundMisses == 0)

let fixture = try String(contentsOfFile: "Brooklyn.gpx", encoding: .utf8)
precondition(fixture.contains("lat=\"\(Session.latitude)\" lon=\"\(Session.longitude)\""))
print("PASS • Session filtering, freshness, uncertainty, source, background timing and GPX pin")
