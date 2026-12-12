import Foundation
import AppKit
import Darwin
import CoreFoundation

let cliVersion = "1.0.5"

enum CLIError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case .message(let value) = self { return value }; return nil }
}

func fail(_ text: String) -> Never {
    FileHandle.standardError.write(Data("\(text)\n".utf8))
    exit(1)
}

func runtime() throws -> RemoteRuntimeState {
    #if CLI_TESTING
    let url = ProcessInfo.processInfo.environment["PHOTOLOG_TEST_STATE_PATH"].map { URL(fileURLWithPath: $0) } ?? RemoteRuntimeState.defaultURL
    #else
    let url = RemoteRuntimeState.defaultURL
    #endif
    guard let data = try? Data(contentsOf: url),
          let state = try? JSONDecoder().decode(RemoteRuntimeState.self, from: data),
          let app = NSRunningApplication(processIdentifier: pid_t(state.pid)),
          app.bundleIdentifier == "com.folio.app", !app.isTerminated,
          app.bundleURL?.standardizedFileURL.path == URL(fileURLWithPath: state.appPath).standardizedFileURL.path,
          app.launchDate.map({ abs($0.timeIntervalSince(state.serviceStartedAt)) < 86400 * 365 && $0 <= state.serviceStartedAt }) ?? false,
          !state.accessCode.isEmpty else {
        throw CLIError.message("Remote service unavailable. Start it in the updated Mac app.")
    }
    return state
}

func run(_ executable: String, _ arguments: [String]) throws {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: executable)
    task.arguments = arguments
    task.standardOutput = FileHandle.nullDevice
    task.standardError = FileHandle.nullDevice
    try task.run()
    task.waitUntilExit()
    guard task.terminationStatus == 0 else { throw CLIError.message("Command failed: \(executable)") }
}

func executableURL() throws -> URL {
    var length: UInt32 = 0
    _ = _NSGetExecutablePath(nil, &length)
    var buffer = [CChar](repeating: 0, count: Int(length))
    guard _NSGetExecutablePath(&buffer, &length) == 0 else { throw CLIError.message("Cannot locate CLI executable.") }
    return URL(fileURLWithPath: String(cString: buffer)).standardizedFileURL.resolvingSymlinksInPath()
}

func downloadRelease() throws -> (URL, URL) {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("photolog-update-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    do {
        let zip = directory.appendingPathComponent("release.zip")
        #if CLI_TESTING
        if let fixture = ProcessInfo.processInfo.environment["PHOTOLOG_TEST_ARCHIVE"] {
            try FileManager.default.copyItem(at: URL(fileURLWithPath: fixture), to: zip)
        } else {
            try fetchOfficialArchive(to: zip)
        }
        #else
        try fetchOfficialArchive(to: zip)
        #endif
        let list = Process()
        let output = Pipe()
        list.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        list.arguments = ["-Z", "-1", zip.path]
        list.standardOutput = output
        list.standardError = FileHandle.nullDevice
        try list.run()
        let listing = output.fileHandleForReading.readDataToEndOfFile()
        list.waitUntilExit()
        guard list.terminationStatus == 0, let names = String(data: listing, encoding: .utf8),
              !names.isEmpty, names.split(separator: "\n").allSatisfy({ name in
                  (name.hasPrefix("Photolog.app/") || name == "__MACOSX/" || name.hasPrefix("__MACOSX/Photolog.app/")) && !name.split(separator: "/").contains("..")
              }) else { throw CLIError.message("Unsafe or invalid release archive.") }
        try run("/usr/bin/ditto", ["-x", "-k", zip.path, directory.path])
        let app = directory.appendingPathComponent("Photolog.app")
        guard let bundle = Bundle(url: app), bundle.bundleIdentifier == "com.folio.app",
              bundle.infoDictionary?["CFBundleShortVersionString"] is String else {
            throw CLIError.message("Downloaded app has an unexpected identity.")
        }
        try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        return (app, directory)
    } catch {
        try? FileManager.default.removeItem(at: directory)
        throw error
    }
}

func isOfficialReleaseURL(_ url: URL) -> Bool {
    url.scheme == "https" && url.host == "github.com" &&
        ["/cychong47/PhotoStory/releases/download/", "/cychong47/folio/releases/download/"]
            .contains(where: { url.path.hasPrefix($0) })
}

func fetchOfficialArchive(to zip: URL) throws {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/cychong47/PhotoStory/releases/latest")!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Photolog-CLI", forHTTPHeaderField: "User-Agent")
        let (metadata, response) = try synchronousRequest(request)
        guard response.statusCode == 200,
              let object = try JSONSerialization.jsonObject(with: metadata) as? [String: Any],
              let assets = object["assets"] as? [[String: Any]],
              let asset = assets.first(where: { $0["name"] as? String == "Photolog.zip" }),
              let address = asset["browser_download_url"] as? String,
              let url = URL(string: address), isOfficialReleaseURL(url) else {
            throw CLIError.message("Could not find the official Photolog.zip release.")
        }
        let (archive, downloadResponse) = try synchronousRequest(URLRequest(url: url))
        guard downloadResponse.statusCode == 200 else { throw CLIError.message("Release download failed.") }
        try archive.write(to: zip)
}

func synchronousRequest(_ request: URLRequest) throws -> (Data, HTTPURLResponse) {
    let semaphore = DispatchSemaphore(value: 0)
    var result: Result<(Data, HTTPURLResponse), Error>?
    let task = URLSession.shared.dataTask(with: request) { data, response, failure in
        if let failure { result = .failure(failure) }
        else if let data, let response = response as? HTTPURLResponse { result = .success((data, response)) }
        else { result = .failure(CLIError.message("Invalid server response.")) }
        semaphore.signal()
    }
    task.resume()
    guard semaphore.wait(timeout: .now() + 120) == .success, let result else {
        task.cancel(); throw CLIError.message("Download timed out.")
    }
    return try result.get()
}

func remoteServiceIsRunning() -> Bool {
    var request = URLRequest(url: URL(string: "http://127.0.0.1:8768/")!)
    request.timeoutInterval = 3
    guard let (body, response) = try? synchronousRequest(request), response.statusCode == 200,
          let html = String(data: body, encoding: .utf8) else { return false }
    return html.contains("<title>Photo Story</title>")
}

func waitForExit(_ applications: [NSRunningApplication], timeout: TimeInterval = 10) -> Bool {
    let deadline = Date().addingTimeInterval(timeout)
    repeat {
        if applications.allSatisfy({ application in
            application.isTerminated || (kill(application.processIdentifier, 0) == -1 && errno == ESRCH)
        }) { return true }
        // AppKit updates NSRunningApplication state through the run loop.
        _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.1))
    } while Date() < deadline
    return false
}

func installedAppURL() throws -> URL {
    if let state = try? runtime() { return URL(fileURLWithPath: state.appPath) }
    let running = NSRunningApplication.runningApplications(withBundleIdentifier: "com.folio.app")
        .filter { !$0.isTerminated }.compactMap(\.bundleURL)
    let paths = Set(running.map { $0.standardizedFileURL.path })
    guard paths.count <= 1 else {
        throw CLIError.message("Multiple Photo Story app installations are running; quit the extra instance before updating.")
    }
    return running.first ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.folio.app")
        ?? URL(fileURLWithPath: "/Applications/Photolog.app")
}

func update(_ kind: String) throws {
    guard kind == "app" || kind == "cli" else { throw CLIError.message("Use: photostory update app|cli") }
    let (app, directory) = try downloadRelease()
    defer { try? FileManager.default.removeItem(at: directory) }
    let fm = FileManager.default
    let destination: URL
    let source: URL
    #if CLI_TESTING
    let testAppPath = ProcessInfo.processInfo.environment["PHOTOLOG_TEST_INSTALLED_APP"]
    #else
    let testAppPath: String? = nil
    #endif
    if kind == "app" {
        source = app
        if let testAppPath { destination = URL(fileURLWithPath: testAppPath) }
        else { destination = try installedAppURL() }
        guard destination.pathExtension == "app", Bundle(url: destination)?.bundleIdentifier == "com.folio.app" else {
            throw CLIError.message("Installed Photo Story app not found.")
        }
        if let current = Bundle(url: destination)?.infoDictionary?["CFBundleShortVersionString"] as? String,
           let available = Bundle(url: app)?.infoDictionary?["CFBundleShortVersionString"] as? String,
           available.compare(current, options: .numeric) != .orderedDescending {
            print("Mac app is already up to date (\(current)).")
            return
        }
    } else {
        let currentCLI = app.appendingPathComponent("Contents/MacOS/photostory")
        let legacyCLI = app.appendingPathComponent("Contents/MacOS/photolog-cli")
        source = fm.isExecutableFile(atPath: currentCLI.path) ? currentCLI : legacyCLI
        destination = try executableURL()
        guard !destination.path.contains(".app/"), fm.isExecutableFile(atPath: source.path) else {
            throw CLIError.message("Install a standalone CLI copy before self-updating, and use a release containing the CLI.")
        }
    }
    let parent = destination.deletingLastPathComponent()
    let staged = parent.appendingPathComponent(".photolog-stage-\(UUID().uuidString)")
    let backup = parent.appendingPathComponent(".photolog-backup-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: staged) }
    try fm.copyItem(at: source, to: staged)
    if kind == "app" && testAppPath == nil {
        if remoteServiceIsRunning() {
            CFPreferencesSetAppValue("remoteServiceEnabled" as CFString, kCFBooleanTrue, "com.folio.app" as CFString)
            guard CFPreferencesAppSynchronize("com.folio.app" as CFString) else {
                throw CLIError.message("Could not preserve remote service settings; update cancelled.")
            }
        }
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: "com.folio.app")
            .filter { $0.bundleURL?.standardizedFileURL == destination.standardizedFileURL }
        for application in running {
            guard application.terminate() else { throw CLIError.message("Could not quit the Mac app.") }
        }
        guard waitForExit(running) else { throw CLIError.message("Mac app did not quit; update cancelled. Check for an open dialog on the Mac.") }
    }
    do {
        try fm.moveItem(at: destination, to: backup)
    } catch {
        if kind == "app" && testAppPath == nil { _ = NSWorkspace.shared.open(destination) }
        throw error
    }
    do {
        try fm.moveItem(at: staged, to: destination)
        #if CLI_TESTING
        if ProcessInfo.processInfo.environment["PHOTOLOG_TEST_FAIL_INSTALL"] == "1" {
            throw CLIError.message("Simulated installation failure.")
        }
        #endif
        if kind == "app" && testAppPath == nil {
            guard NSWorkspace.shared.open(destination) else { throw CLIError.message("Could not reopen the updated app.") }
            var running = false
            for _ in 0..<150 {
                running = NSRunningApplication.runningApplications(withBundleIdentifier: "com.folio.app")
                    .contains { !$0.isTerminated && $0.bundleURL?.standardizedFileURL == destination.standardizedFileURL }
                if running { break }
                Thread.sleep(forTimeInterval: 0.1)
            }
            guard running else { throw CLIError.message("Updated app did not start.") }
        }
    } catch {
        try? fm.removeItem(at: destination)
        do { try fm.moveItem(at: backup, to: destination) }
        catch { throw CLIError.message("Update failed and rollback failed. The original is at \(backup.path).") }
        if kind == "app" && testAppPath == nil { _ = NSWorkspace.shared.open(destination) }
        throw error
    }
    if (try? fm.removeItem(at: backup)) == nil {
        FileHandle.standardError.write(Data("Previous version retained at \(backup.path)\n".utf8))
    }
    if kind == "cli" {
        let aliasName = destination.lastPathComponent == "photolog" ? "photostory" :
            (destination.lastPathComponent == "photostory" ? "photolog" : nil)
        if let aliasName {
            let alias = parent.appendingPathComponent(aliasName)
            if !fm.fileExists(atPath: alias.path), (try? fm.destinationOfSymbolicLink(atPath: alias.path)) == nil {
                do { try fm.createSymbolicLink(atPath: alias.path, withDestinationPath: destination.lastPathComponent) }
                catch { FileHandle.standardError.write(Data("Could not create \(aliasName) alias: \(error.localizedDescription)\n".utf8)) }
            }
        }
    }
    print("Updated \(kind): \(destination.path)")
}

let args = Array(CommandLine.arguments.dropFirst())
do {
    switch args.first ?? "help" {
    #if CLI_TESTING
    case "test-release-url":
        guard let address = args.dropFirst().first, let url = URL(string: address), isOfficialReleaseURL(url) else {
            throw CLIError.message("Untrusted release URL")
        }
    #endif
    case "version", "--version":
        print("CLI: \(cliVersion)")
        if let state = try? runtime() { print("Running app: \(state.appVersion) (\(state.appPath))") }
        else if let url = NSRunningApplication.runningApplications(withBundleIdentifier: "com.folio.app").first?.bundleURL
                ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.folio.app"),
                let version = Bundle(url: url)?.infoDictionary?["CFBundleShortVersionString"] as? String {
            print("Installed app: \(version) (\(url.path))")
        } else { print("Mac app: unavailable") }
    case "auth": print(try runtime().accessCode)
    case "stats":
        let state = try runtime()
        print("Since service start: \(state.serviceStartedAt)")
        print("Saved drafts: \(state.savedDrafts)\nCurrent scan events: \(state.currentEvents)\nCurrent scan photos: \(state.currentPhotos)")
        print("Successful scans: \(state.successfulScans)\nDrafts created remotely: \(state.createdDrafts)\nBrowser sessions started: \(state.totalSessions)")
        print("Active sessions: \(state.sessions.filter { Date().timeIntervalSince($0.lastSeenAt) <= RemoteRuntimeState.inactivitySeconds }.count)")
    case "sessions":
        let state = try runtime()
        if state.sessions.isEmpty { print("No browser sessions since service start.") }
        for session in state.sessions {
            let active = Date().timeIntervalSince(session.lastSeenAt) <= RemoteRuntimeState.inactivitySeconds
            let seconds = max(0, Int(session.lastSeenAt.timeIntervalSince(session.startedAt)))
            print("\(session.id)  \(active ? "active" : "inactive")  started: \(session.startedAt)  last: \(session.lastSeenAt)  duration: ~\(seconds)s  heartbeats: \(session.heartbeats)")
        }
    case "update": try update(args.dropFirst().first ?? "")
    case "help", "--help", "-h": print("Usage: photostory {version|auth|stats|sessions|update app|update cli}")
    default: throw CLIError.message("Unknown command. Use photostory help.")
    }
} catch { fail(error.localizedDescription) }
