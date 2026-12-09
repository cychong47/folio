import XCTest
@testable import Photolog

final class UpdateArchiveExtractorTests: XCTestCase {
    func testExtractsValidMacAppArchive() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let app = directory.appendingPathComponent("Photolog.app/Contents")
        let bin = app.appendingPathComponent("MacOS")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        let plist: [String: Any] = ["CFBundleIdentifier": "com.folio.app", "CFBundleExecutable": "Photolog", "CFBundlePackageType": "APPL"]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: app.appendingPathComponent("Info.plist"))
        let executable = bin.appendingPathComponent("Photolog")
        FileManager.default.createFile(atPath: executable.path, contents: Data("test".utf8), attributes: [.posixPermissions: 0o755])
        let archive = directory.appendingPathComponent("Photolog.zip")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        task.arguments = ["-c", "-k", "--keepParent", app.deletingLastPathComponent().path, archive.path]
        try task.run()
        task.waitUntilExit()
        XCTAssertEqual(task.terminationStatus, 0)
        let extracted = try UpdateArchiveExtractor.extract(archive: archive, into: directory.appendingPathComponent("output"))
        XCTAssertEqual(Bundle(url: extracted)?.bundleIdentifier, "com.folio.app")
    }

    func testRejectsInvalidDownloadAndInvalidArchive() throws {
        let url = URL(string: "https://example.com/Photolog.zip")!
        let response = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!
        XCTAssertThrowsError(try UpdateArchiveExtractor.validate(response: response))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let archive = directory.appendingPathComponent("Photolog.zip")
        try Data("not an archive".utf8).write(to: archive)
        XCTAssertThrowsError(try UpdateArchiveExtractor.extract(archive: archive, into: directory.appendingPathComponent("output")))
    }

    func testRejectsStandaloneCLIArchive() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let cli = directory.appendingPathComponent("photolog")
        try Data("CLI".utf8).write(to: cli)
        let archive = directory.appendingPathComponent("cli.zip")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        task.arguments = ["-c", "-k", cli.path, archive.path]
        try task.run()
        task.waitUntilExit()
        XCTAssertEqual(task.terminationStatus, 0)
        XCTAssertThrowsError(try UpdateArchiveExtractor.extract(archive: archive, into: directory.appendingPathComponent("output")))
    }
}
