import Foundation

enum UpdateArchiveExtractor {
    enum Failure: LocalizedError {
        case httpStatus(Int)
        case invalidResponse
        case extraction(String)
        case invalidApp

        var errorDescription: String? {
            switch self {
            case .httpStatus(let status): return "Update download failed (HTTP \(status))."
            case .invalidResponse: return "Update download returned an invalid response."
            case .extraction(let detail): return "Could not extract the update: \(detail)"
            case .invalidApp: return "The update archive does not contain a valid Photo Story app."
            }
        }
    }

    static func validate(response: URLResponse) throws {
        guard let response = response as? HTTPURLResponse else { throw Failure.invalidResponse }
        guard (200...299).contains(response.statusCode) else { throw Failure.httpStatus(response.statusCode) }
    }

    static func extract(archive: URL, into directory: URL) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let process = Process()
        let errorOutput = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", archive.path, directory.path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errorOutput
        do { try process.run() }
        catch { throw Failure.extraction(error.localizedDescription) }
        let detail = errorOutput.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            let message = String(data: detail, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            throw Failure.extraction(message?.isEmpty == false ? message! : "invalid archive")
        }
        let app = directory.appendingPathComponent("Photolog.app", isDirectory: true)
        guard let bundle = Bundle(url: app), bundle.bundleIdentifier == "com.folio.app",
              let executable = bundle.executableURL,
              FileManager.default.isExecutableFile(atPath: executable.path) else { throw Failure.invalidApp }
        return app
    }
}
