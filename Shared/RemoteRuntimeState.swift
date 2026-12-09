import Foundation

struct RemoteRuntimeState: Codable {
    struct Session: Codable {
        var id: String
        var startedAt: Date
        var lastSeenAt: Date
        var heartbeats: Int
    }
    var pid: Int32
    var appVersion: String
    var appPath: String
    var accessCode: String
    var serviceStartedAt: Date
    var savedDrafts: Int
    var currentEvents: Int
    var currentPhotos: Int
    var successfulScans: Int
    var createdDrafts: Int
    var totalSessions: Int
    var sessions: [Session]

    static let inactivitySeconds: TimeInterval = 45
    static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Photolog/remote-cli", isDirectory: true)
    }
    static var defaultURL: URL { defaultDirectory.appendingPathComponent("state.json") }
}
