import Foundation

/// Runtime credentials are stored inside an owner-only directory, never served over HTTP.
struct RemoteRuntimeStore {
    let directory: URL
    init(directory: URL = RemoteRuntimeState.defaultDirectory) { self.directory = directory }

    func write(_ state: RemoteRuntimeState) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
        let data = try JSONEncoder().encode(state)
        let temporary = directory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: temporary) }
        guard fm.createFile(atPath: temporary.path, contents: nil, attributes: [.posixPermissions: 0o600]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try data.write(to: temporary)
        let target = directory.appendingPathComponent("state.json")
        if rename(temporary.path, target.path) != 0 { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
    }

    func remove() {
        try? FileManager.default.removeItem(at: directory.appendingPathComponent("state.json"))
    }
}
