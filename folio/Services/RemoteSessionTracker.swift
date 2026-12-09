import Foundation

struct RemoteSessionTracker {
    private(set) var total = 0
    private(set) var sessions: [String: RemoteRuntimeState.Session] = [:]
    private var activeTabs: [String: String] = [:]

    mutating func record(tabID: UUID, at now: Date) {
        let tab = tabID.uuidString
        if let key = activeTabs[tab], var session = sessions[key],
           now.timeIntervalSince(session.lastSeenAt) <= RemoteRuntimeState.inactivitySeconds {
            session.lastSeenAt = now
            session.heartbeats += 1
            sessions[key] = session
            return
        }
        if sessions.count >= 1000, let oldest = sessions.min(by: { $0.value.lastSeenAt < $1.value.lastSeenAt })?.key {
            sessions.removeValue(forKey: oldest)
            activeTabs = activeTabs.filter { $0.value != oldest }
        }
        let id = UUID().uuidString
        total += 1
        sessions[id] = .init(id: id, startedAt: now, lastSeenAt: now, heartbeats: 1)
        activeTabs[tab] = id
    }
}
