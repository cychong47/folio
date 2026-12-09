import Foundation
import AppKit
import Photos
import Network

@MainActor
final class RemoteCurationService: ObservableObject {
    @Published private(set) var status = "Stopped"
    @Published private(set) var accessCode = ""
    private var server: RemoteHTTPServer?
    private let curation: CurationStore
    private var settings: AppSettings?
    private var drafts: PostDraftStore?
    private var busy = false
    nonisolated static let port: UInt16 = 8768
    private let listenPort: UInt16
    private let runtimeStore: RemoteRuntimeStore?
    private var runtimePublished = false
    private var startedAt = Date()
    private var successfulScans = 0
    private var createdDrafts = 0
    private var sessionTracker = RemoteSessionTracker()
    private var runtimeTimer: Timer?
    private var generation = UUID()

    convenience init() {
        self.init(curation: CurationStore())
    }

    init(curation: CurationStore, port: UInt16 = RemoteCurationService.port, runtimeStore: RemoteRuntimeStore? = nil) {
        self.curation = curation
        self.listenPort = port
        self.runtimeStore = runtimeStore ?? (port == Self.port ? RemoteRuntimeStore() : nil)
    }

    func start(settings: AppSettings, drafts: PostDraftStore) {
        guard server == nil else { return }
        generation = UUID()
        let currentGeneration = generation
        self.settings = settings
        self.drafts = drafts
        startedAt = Date()
        successfulScans = 0
        createdDrafts = 0
        sessionTracker = RemoteSessionTracker()
        accessCode = UUID().uuidString + UUID().uuidString
        do {
            let server = try RemoteHTTPServer(port: listenPort) { [weak self] request, reply in
                Task { @MainActor in
                    guard let self else { reply(.text(503, "Service stopped")); return }
                    await self.handle(request, reply: reply)
                }
            }
            self.server = server
            status = "Starting"
            server.start { [weak self] state in
                Task { @MainActor in
                    guard let self, self.generation == currentGeneration else { return }
                    switch state {
                    case .ready:
                        self.status = "Running"
                        self.publishRuntimeState()
                        self.runtimeTimer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
                            Task { @MainActor in self?.publishRuntimeState() }
                        }
                    case .failed(let error):
                        self.status = "Failed: \(error.localizedDescription)"
                        self.runtimeTimer?.invalidate()
                        self.runtimeTimer = nil
                        if self.runtimePublished { self.runtimeStore?.remove(); self.runtimePublished = false }
                        self.server = nil
                        self.accessCode = ""
                    case .cancelled: self.status = "Stopped"
                    default: break
                    }
                }
            }
        } catch { status = "Failed: \(error.localizedDescription)"; accessCode = "" }
    }

    func stop() {
        generation = UUID()
        runtimeTimer?.invalidate()
        runtimeTimer = nil
        if runtimePublished { runtimeStore?.remove(); runtimePublished = false }
        server?.stop()
        server = nil
        accessCode = ""
        status = "Stopped"
    }

    private func publishRuntimeState() {
        guard status == "Running", let runtimeStore else { return }
        let state = RemoteRuntimeState(
            pid: ProcessInfo.processInfo.processIdentifier,
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown",
            appPath: Bundle.main.bundleURL.path,
            accessCode: accessCode,
            serviceStartedAt: startedAt,
            savedDrafts: drafts?.autosavedDraftCount ?? 0,
            currentEvents: curation.clusters.count,
            currentPhotos: curation.clusters.reduce(0) { $0 + $1.assets.count },
            successfulScans: successfulScans,
            createdDrafts: createdDrafts,
            totalSessions: sessionTracker.total,
            sessions: sessionTracker.sessions.values.sorted { $0.startedAt < $1.startedAt }
        )
        do { try runtimeStore.write(state); runtimePublished = true }
        catch { NSLog("[Photolog] Cannot write CLI runtime state: %@", error.localizedDescription) }
    }

    private func recordSession(_ request: RemoteHTTPServer.Request) {
        guard let raw = request.headers["x-photo-story-session"], let id = UUID(uuidString: raw) else { return }
        sessionTracker.record(tabID: id, at: Date())
        publishRuntimeState()
    }

    private func json(_ object: Any, status: Int = 200) -> RemoteHTTPServer.Response {
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return .text(500, "Encoding failed") }
        return .init(status: status, type: "application/json", body: data)
    }

    private func handle(_ request: RemoteHTTPServer.Request, reply: @escaping (RemoteHTTPServer.Response) -> Void) async {
        if request.method == "GET" && request.path == "/" {
            reply(.init(status: 200, type: "text/html; charset=utf-8", body: Data(RemoteWebPage.html.utf8)))
            return
        }
        guard !accessCode.isEmpty, request.headers["x-photo-story-token"] == accessCode else {
            reply(.text(401, "Invalid access code")); return
        }
        let input = (try? JSONSerialization.jsonObject(with: request.body)) as? [String: Any] ?? [:]
        switch (request.method, request.path) {
        case ("GET", "/api/health"):
            recordSession(request)
            reply(json(["status": "ok", "busy": busy]))
        case ("GET", "/api/events"):
            let events: [[String: Any]] = curation.clusters.map { cluster in
                ["id": cluster.id.uuidString, "name": cluster.name, "date": cluster.displayDateText(),
                 "photos": cluster.assets.map { ["id": $0.id.uuidString, "filename": $0.filename, "selected": $0.isSelected] as [String: Any] }]
            }
            reply(json(["events": events, "busy": busy, "authorization": curation.lastAuthStatus]))
        case ("POST", "/api/scan"):
            guard !busy else { reply(.text(409, "A scan or export is already running")); return }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.isLenient = false
            guard let startText = input["start"] as? String, let endText = input["end"] as? String,
                  let start = formatter.date(from: startText), let end = formatter.date(from: endText), start <= end else {
                reply(.text(400, "Invalid date range")); return
            }
            guard [.authorized, .limited].contains(PHPhotoLibrary.authorizationStatus(for: .readWrite)) else {
                reply(.text(400, "Grant Photos access in the Mac app first")); return
            }
            busy = true
            Task { @MainActor in
                await curation.ingest(startDate: start, endDate: end)
                busy = false
                successfulScans += 1
                publishRuntimeState()
            }
            reply(json(["started": true]))
        case ("POST", "/api/select"):
            guard !busy, let id = (input["id"] as? String).flatMap(UUID.init(uuidString:)),
                  let selected = input["selected"] as? Bool else { reply(.text(400, "Invalid selection")); return }
            for ci in curation.clusters.indices {
                if let ai = curation.clusters[ci].assets.firstIndex(where: { $0.id == id }) {
                    curation.clusters[ci].assets[ai].isSelected = selected
                    reply(json(["selected": selected])); return
                }
            }
            reply(.text(404, "Photo not found"))
        case ("POST", "/api/create"):
            guard !busy, curation.totalSelectedCount > 0, let settings, let drafts else {
                reply(.text(400, "Select photos before creating a draft")); return
            }
            busy = true
            curation.exportedMarkdown = nil
            curation.exportError = nil
            await curation.export(settings: settings)
            busy = false
            guard let body = curation.exportedMarkdown else { reply(.text(400, curation.exportError ?? "Export failed")); return }
            let date = curation.exportedPostDate ?? Date()
            let photos = ContentView.resolvedPhotos(from: body, postDate: date, settings: settings)
            let id = drafts.createDraft(markdown: body, date: date, photos: photos)
            createdDrafts += 1
            publishRuntimeState()
            reply(json(["id": id.uuidString]))
        case ("GET", "/api/drafts"):
            guard let drafts, let data = try? JSONEncoder().encode(drafts.remoteDrafts) else { reply(.text(500, "Drafts unavailable")); return }
            reply(.init(status: 200, type: "application/json", body: data))
        case ("POST", "/api/draft"):
            guard let drafts, let id = (input["id"] as? String).flatMap(UUID.init(uuidString:)),
                  let revision = input["revision"] as? String, let title = input["title"] as? String,
                  let markdown = input["markdown"] as? String else { reply(.text(400, "Invalid draft")); return }
            switch drafts.updateRemoteDraft(id, revision: revision, title: title, markdown: markdown) {
            case .conflict: reply(.text(409, "Draft changed elsewhere; copy your text and reload"))
            case .missing: reply(.text(404, "Draft not found"))
            case .saved(let draft):
                guard let data = try? JSONEncoder().encode(draft) else { reply(.text(500, "Encoding failed")); return }
                reply(.init(status: 200, type: "application/json", body: data))
            }
        default:
            if request.method == "GET", request.path.hasPrefix("/api/photo/"),
               let id = UUID(uuidString: String(request.path.dropFirst("/api/photo/".count))),
               let asset = curation.clusters.flatMap(\.assets).first(where: { $0.id == id })?.phAsset {
                let options = PHImageRequestOptions()
                options.isNetworkAccessAllowed = true
                options.deliveryMode = .highQualityFormat
                PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: 300, height: 300), contentMode: .aspectFill, options: options) { image, info in
                    guard !(info?[PHImageResultIsDegradedKey] as? Bool ?? false) else { return }
                    guard let tiff = image?.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
                          let data = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.75]) else {
                        reply(.text(404, "Thumbnail unavailable")); return
                    }
                    reply(.init(status: 200, type: "image/jpeg", body: data))
                }
            } else { reply(.text(404, "Not found")) }
        }
    }
}
