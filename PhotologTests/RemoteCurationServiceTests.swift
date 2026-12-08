import XCTest
@testable import Photolog

@MainActor
final class RemoteCurationServiceTests: XCTestCase {
    func testHealthRequiresCodeAndServiceStops() async throws {
        let directory = URL(fileURLWithPath: "/private/tmp", isDirectory: true).appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let suite = "com.folio.test.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = AppSettings(defaults: defaults)
        let profile = BlogProfile(id: UUID(), name: "Test", staticImagesPath: directory.appendingPathComponent("images").path, staticImagesSubpath: "", maxImageDimension: nil, stripEXIF: false)
        settings.profiles = [profile]
        settings.selectedProfileID = profile.id
        let curation = CurationStore()
        let source = directory.appendingPathComponent("test.jpg")
        try Data("test image".utf8).write(to: source)
        let photo = CurationAsset(url: source, filename: "test.jpg", timestamp: Date(), pixelSize: CGSize(width: 100, height: 100))
        curation.clusters = [EventCluster(name: "Test event", assets: [photo], startDate: photo.timestamp, endDate: photo.timestamp)]
        let service = RemoteCurationService(curation: curation, port: 18768)
        let drafts = PostDraftStore(storageURL: directory.appendingPathComponent("drafts.json"))
        let draftID = drafts.createDraft(markdown: "Original", date: Date(), photos: [])
        service.start(settings: settings, drafts: drafts)
        defer { service.stop() }
        for _ in 0..<50 where service.status == "Starting" {
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTAssertEqual(service.status, "Running")
        let url = URL(string: "http://127.0.0.1:18768/api/health")!
        var request = URLRequest(url: url)
        let (_, unauthorized) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((unauthorized as? HTTPURLResponse)?.statusCode, 401)
        request.setValue(service.accessCode, forHTTPHeaderField: "X-Photo-Story-Token")
        let (data, authorized) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((authorized as? HTTPURLResponse)?.statusCode, 200)
        XCTAssertEqual((try JSONSerialization.jsonObject(with: data) as? [String: Any])?["status"] as? String, "ok")
        request.url = URL(string: "http://127.0.0.1:18768/api/events")!
        let (eventsData, _) = try await URLSession.shared.data(for: request)
        let events = try XCTUnwrap((try JSONSerialization.jsonObject(with: eventsData) as? [String: Any])?["events"] as? [[String: Any]])
        XCTAssertEqual(events.first?["name"] as? String, "Test event")
        request.url = URL(string: "http://127.0.0.1:18768/api/create")!
        request.httpMethod = "POST"
        request.httpBody = Data("{}".utf8)
        let (_, noSelection) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((noSelection as? HTTPURLResponse)?.statusCode, 400)
        request.url = URL(string: "http://127.0.0.1:18768/api/select")!
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: ["id": photo.id.uuidString, "selected": true])
        let (_, selection) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((selection as? HTTPURLResponse)?.statusCode, 200)
        XCTAssertEqual(curation.totalSelectedCount, 1)
        request.url = URL(string: "http://127.0.0.1:18768/api/create")!
        request.httpBody = Data("{}".utf8)
        let (createdData, created) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((created as? HTTPURLResponse)?.statusCode, 200)
        let createdIDString = try XCTUnwrap((try JSONSerialization.jsonObject(with: createdData) as? [String: String])?["id"])
        let createdID = try XCTUnwrap(UUID(uuidString: createdIDString))
        let createdDraft = try XCTUnwrap(drafts.draft(for: createdID))
        XCTAssertTrue(createdDraft.markdownBody.contains("test.jpg"))
        XCTAssertEqual(createdDraft.photos.count, 1)
        settings.profiles = []
        let (_, failedExport) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((failedExport as? HTTPURLResponse)?.statusCode, 400)
        XCTAssertEqual(drafts.autosavedDraftCount, 2)
        let revision = try XCTUnwrap(drafts.remoteDraft(for: draftID)?.revision)
        request.url = URL(string: "http://127.0.0.1:18768/api/draft")!
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: ["id": draftID.uuidString, "revision": revision, "title": "iPad", "markdown": "Edited"])
        let (_, saved) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((saved as? HTTPURLResponse)?.statusCode, 200)
        XCTAssertEqual(drafts.draft(for: draftID)?.markdownBody, "Edited")
        let (_, stale) = try await URLSession.shared.data(for: request)
        XCTAssertEqual((stale as? HTTPURLResponse)?.statusCode, 409)
        XCTAssertEqual(drafts.draft(for: draftID)?.markdownBody, "Edited")
        service.stop()
        XCTAssertEqual(service.status, "Stopped")
        XCTAssertTrue(service.accessCode.isEmpty)
    }
}
