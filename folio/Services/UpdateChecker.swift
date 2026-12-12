import Foundation
import AppKit

@MainActor
final class UpdateChecker: ObservableObject {

    enum State {
        case idle
        case checking
        case upToDate
        case available(tagName: String, downloadURL: String)
        case downloading
        case readyToInstall(newAppURL: URL)
        case error(String)
    }

    @Published var state: State = .idle

    let currentVersion: String
    private static let releasesURL = URL(string: "https://api.github.com/repos/cychong47/PhotoStory/releases/latest")!

    init() {
        currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    func checkForUpdates() {
        // If an update is already extracted and ready, don't re-check — just re-show the popup.
        if case .readyToInstall = state { return }
        Task { await _check() }
    }

    func downloadAndInstall(downloadURL: String) {
        Task { await _download(from: downloadURL) }
    }

    /// Replaces the running app bundle with `newAppURL`, then relaunches.
    /// Writes a shell script to /tmp and runs it via nohup so it outlives this process.
    func installAndRelaunch(from newAppURL: URL) {
        let src = newAppURL.path
        let dst = Bundle.main.bundleURL.path
        // Copy into the parent dir so cp creates dst fresh; copying *to* an existing
        // directory would nest src inside dst instead of replacing it.
        let dstParent = (dst as NSString).deletingLastPathComponent

        // POSIX single-quote escape: ' → '\''
        func esc(_ s: String) -> String { s.replacingOccurrences(of: "'", with: "'\\''") }

        // Write the update steps to a script file so they survive after Photolog exits.
        let scriptPath = (NSTemporaryDirectory() as NSString)
            .appendingPathComponent("folio_update.sh")
        let logPath = (NSTemporaryDirectory() as NSString)
            .appendingPathComponent("folio_update.log")
        let script = """
        #!/bin/sh
        exec >'\(esc(logPath))' 2>&1
        set -x
        sleep 2
        rm -rf '\(esc(dst))'
        cp -Rf '\(esc(src))' '\(esc(dstParent))'
        xattr -dr com.apple.quarantine '\(esc(dst))' 2>/dev/null || true
        open '\(esc(dst))'
        """
        try? script.write(toFile: scriptPath, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o755],
                                               ofItemAtPath: scriptPath)

        // nohup + & ensures the script is fully detached from this process group
        // and won't be killed when NSApp.terminate() runs.
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "nohup sh '\(esc(scriptPath))' >/dev/null 2>&1 &"]
        task.standardInput = FileHandle.nullDevice
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        try? task.run()

        // Give nohup time to fork the detached script before we exit.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            NSApp.terminate(nil)
        }
    }

    // MARK: - Private

    private func _check() async {
        state = .checking
        do {
            var req = URLRequest(url: Self.releasesURL)
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            req.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                state = .error("Server returned HTTP \(code)")
                return
            }
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tagName = json["tag_name"] as? String else {
                state = .error("Could not parse release info from GitHub.")
                return
            }
            let assets = json["assets"] as? [[String: Any]] ?? []
            let zipAsset = assets.first { ($0["name"] as? String) == "Photolog.zip" }
            let downloadURL = zipAsset?["browser_download_url"] as? String ?? ""

            let remoteVersion = tagName.hasPrefix("v") ? String(tagName.dropFirst()) : tagName
            if isNewer(remote: remoteVersion, current: currentVersion) {
                state = .available(tagName: tagName, downloadURL: downloadURL)
            } else {
                state = .upToDate
            }
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    private func _download(from urlString: String) async {
        guard !urlString.isEmpty, let url = URL(string: urlString) else {
            state = .error("No download asset found for this release.")
            return
        }
        state = .downloading
        do {
            let (downloadURL, response) = try await URLSession.shared.download(from: url)
            try UpdateArchiveExtractor.validate(response: response)
            // URLSession owns its temporary file. Copy it before yielding to another task.
            let staging = FileManager.default.temporaryDirectory
                .appendingPathComponent("PhotologUpdate-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
            let archive = staging.appendingPathComponent("Photolog.zip")
            do {
                try FileManager.default.copyItem(at: downloadURL, to: archive)
                let app = try await Task.detached {
                    try UpdateArchiveExtractor.extract(archive: archive, into: staging)
                }.value
                try? FileManager.default.removeItem(at: archive)
                state = .readyToInstall(newAppURL: app)
            } catch {
                try? FileManager.default.removeItem(at: staging)
                throw error
            }
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    private func isNewer(remote: String, current: String) -> Bool {
        let r = remote.split(separator: ".").compactMap { Int($0) }
        let c = current.split(separator: ".").compactMap { Int($0) }
        let count = max(r.count, c.count)
        for i in 0..<count {
            let rv = i < r.count ? r[i] : 0
            let cv = i < c.count ? c[i] : 0
            if rv > cv { return true }
            if rv < cv { return false }
        }
        return false
    }
}
