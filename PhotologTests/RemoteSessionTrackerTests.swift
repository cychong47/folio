import XCTest
@testable import Photolog

final class RemoteSessionTrackerTests: XCTestCase {
    func testHeartbeatAndTimeoutRetainSeparateSessionDurations() {
        var tracker = RemoteSessionTracker()
        let tab = UUID()
        let start = Date(timeIntervalSince1970: 1000)
        tracker.record(tabID: tab, at: start)
        tracker.record(tabID: tab, at: start.addingTimeInterval(15))
        tracker.record(tabID: UUID(), at: start.addingTimeInterval(16))
        tracker.record(tabID: tab, at: start.addingTimeInterval(61))
        XCTAssertEqual(tracker.total, 3)
        XCTAssertEqual(tracker.sessions.count, 3)
        let original = tracker.sessions.values.first { $0.startedAt == start }
        XCTAssertEqual(original?.heartbeats, 2)
        XCTAssertEqual(original?.lastSeenAt.timeIntervalSince(start), 15)
    }
}
