import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var pendingPost: PendingPost
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var postDraftStore: PostDraftStore
    @Environment(\.openWindow) private var openWindow
    @State private var isDragTargeted = false
    @State private var importTotal: Int = 0
    @State private var importCompleted: Int = 0
    @State private var browsing = false
    @State private var curating = false
    @State private var welcomeResizeTrigger = 0
    @State private var mainDraftID: UUID?
    @State private var datePickerPresentation: DateRangePickerPresentation?
    @StateObject private var curationStore = CurationStore()

    private var isImporting: Bool { importTotal > 0 }
    private var isWelcomeMode: Bool {
        pendingPost.isEmpty && !browsing && !curating
    }
    private var minimumWindowHeight: CGFloat {
        isWelcomeMode ? MainWindowSizing.welcomeSize.height : 500
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if !pendingPost.isEmpty {
                PostEditorView()
            } else if browsing {
                PostListView(
                    onBack: { browsing = false },
                    onSelect: { summary in
                        let photos = Self.resolvedPhotos(from: summary.bodyText, postDate: summary.date, settings: settings)
                        let draftID = postDraftStore.createDraft(from: summary, photos: photos)
                        openWindow(id: "post-editor", value: draftID)
                    }
                )
            } else if curating {
                PhotoCurationView(
                    store: curationStore,
                    onBack: { curating = false },
                    onCreatePost: { markdown, date in
                        let photos = Self.resolvedPhotos(from: markdown, postDate: date, settings: settings)
                        let draftID = postDraftStore.createDraft(markdown: markdown, date: date, photos: photos)
                        openWindow(id: "post-editor", value: draftID)
                    }
                )
                .environmentObject(settings)
            } else {
                WelcomeView(
                    isDragTargeted: isDragTargeted,
                    hasCurationSession: !curationStore.clusters.isEmpty,
                    onBrowse: { browsing = true },
                    onCurate: { openDatePicker() },
                    onResumeCuration: { curating = true },
                    onResumeDraft: { resumeLatestDraft() }
                )
            }

            DropZone(
                isDragTargeted: $isDragTargeted,
                onImportStarted: { total in
                    importTotal = total
                    importCompleted = 0
                },
                onProgress: { completed, total in
                    importCompleted = completed
                    importTotal = total
                },
                onDrop: handleDroppedPhotos
            )

            if isImporting {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                VStack(spacing: 12) {
                    ProgressView(value: Double(importCompleted), total: Double(importTotal))
                        .progressViewStyle(.linear)
                        .frame(width: 160)
                    Text("Importing \(importCompleted) / \(importTotal)")
                        .foregroundStyle(.white)
                        .font(.headline)
                }
                .padding(24)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if !curating { SettingsGearButton() }
            }
        }
        .frame(minWidth: 800, minHeight: minimumWindowHeight)
        .background(
            WindowFrameResetter(
                isEnabled: isWelcomeMode,
                trigger: welcomeResizeTrigger,
                targetSize: MainWindowSizing.welcomeSize
            )
            .frame(width: 0, height: 0)
        )
        .onAppear {
            if isWelcomeMode {
                welcomeResizeTrigger += 1
            }
        }
        .onChange(of: isWelcomeMode) { isWelcome in
            guard isWelcome else { return }
            welcomeResizeTrigger += 1
        }
        .onChange(of: pendingPost.photos) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.title) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.slug) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.markdownBody) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.categories) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.tags) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.series) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.dateOverride) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.existingFileURL) { _ in autosaveMainDraft() }
        .onChange(of: pendingPost.lastPublished != nil) { _ in autosaveMainDraft() }
        .sheet(item: $datePickerPresentation) { presentation in
            DateRangePickerView(
                isPresented: datePickerPresentedBinding,
                recentPosts: presentation.recentPosts
            ) { start, end, noLocationTimeZone in
                curating = true
                Task {
                    await curationStore.ingest(
                        startDate: start,
                        endDate: end,
                        noLocationTimeZone: noLocationTimeZone
                    )
                }
            }
        }
    }

    private func openDatePicker() {
        datePickerPresentation = DateRangePickerPresentation(recentPosts: recentPostsForDatePicker())
    }

    private var datePickerPresentedBinding: Binding<Bool> {
        Binding(
            get: { datePickerPresentation != nil },
            set: { isPresented in
                if !isPresented {
                    datePickerPresentation = nil
                }
            }
        )
    }

    private func recentPostsForDatePicker() -> [PostSummary] {
        guard !settings.contentPath.isEmpty else { return [] }
        return Array(PostIndexer.scan(contentPath: settings.contentPath).prefix(5))
    }

    private func autosaveMainDraft() {
        if pendingPost.lastPublished != nil {
            removeMainDraft()
            return
        }

        guard !pendingPost.isEmpty || !pendingPost.markdownBody.isEmpty else {
            removeMainDraft()
            return
        }

        if let mainDraftID {
            postDraftStore.replaceDraft(mainDraftID, with: pendingPost)
        } else {
            mainDraftID = postDraftStore.createDraft(from: pendingPost)
        }
    }

    private func removeMainDraft() {
        guard let mainDraftID else { return }
        postDraftStore.removeDraft(mainDraftID)
        self.mainDraftID = nil
    }

    private func resumeLatestDraft() {
        guard let draftID = postDraftStore.latestDraftID else { return }
        openWindow(id: "post-editor", value: draftID)
    }

    /// Parses image references from markdown body and resolves them to ExportedPhoto instances
    /// pointing at files already on disk in staticImagesPath.
    static func resolvedPhotos(from body: String, postDate: Date, settings: AppSettings) -> [ExportedPhoto] {
        let pattern = #"!\[.*?\]\(([^)]+)\)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let staticBase = URL(fileURLWithPath: settings.staticImagesPath)
        let prefix = settings.imageURLPrefix

        var photos: [ExportedPhoto] = []
        var seen = Set<String>()
        for line in body.components(separatedBy: "\n") {
            let ns = line as NSString
            let matches = regex.matches(in: line, range: NSRange(location: 0, length: ns.length))
            for match in matches {
                guard let range = Range(match.range(at: 1), in: line) else { continue }
                let markdownPath = String(line[range])
                guard seen.insert(markdownPath).inserted else { continue }

                // Strip imageURLPrefix to get path relative to staticImagesPath
                let stripped: String
                let normalizedPrefix = prefix.hasSuffix("/") ? String(prefix.dropLast()) : prefix
                if markdownPath.hasPrefix(normalizedPrefix + "/") {
                    stripped = String(markdownPath.dropFirst(normalizedPrefix.count + 1))
                } else if markdownPath.hasPrefix(normalizedPrefix) {
                    stripped = String(markdownPath.dropFirst(normalizedPrefix.count))
                } else {
                    stripped = (markdownPath as NSString).lastPathComponent
                }

                let localURL = staticBase.appendingPathComponent(stripped)
                guard FileManager.default.fileExists(atPath: localURL.path) else { continue }

                let filename = localURL.lastPathComponent
                let exifDate = PhotoExporter.readEXIFDate(from: localURL) ?? postDate
                photos.append(ExportedPhoto(
                    filename: filename,
                    markdownPath: markdownPath,
                    localURL: localURL,
                    exifDate: exifDate
                ))
            }
        }
        return photos
    }

    private func handleDroppedPhotos(_ photos: [ExportedPhoto]) {
        importTotal = 0
        importCompleted = 0
        guard !photos.isEmpty else { return }

        let existingFilenames = Set(pendingPost.photos.map(\.filename))
        let newPhotos = photos.filter { !existingFilenames.contains($0.filename) }
        guard !newPhotos.isEmpty else { return }

        pendingPost.lastPublished = nil
        pendingPost.photos.append(contentsOf: newPhotos)

        let allPhotos = pendingPost.photos
        let date = allPhotos.first?.exifDate ?? Date()

        if pendingPost.slug.isEmpty {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM-dd"
            pendingPost.slug = f.string(from: date)
        }

        if pendingPost.markdownBody.isEmpty {
            // First drop on the welcome screen — generate the full initial body.
            pendingPost.markdownBody = MarkdownGenerator.initialBody(photos: allPhotos)
        } else {
            // Editor already open — append refs for new photos only to preserve edits.
            for photo in newPhotos {
                pendingPost.markdownBody = MarkdownGenerator.appendPhotoRef(
                    photo: photo, to: pendingPost.markdownBody)
            }
        }
    }
}

// MARK: - NSViewRepresentable wrapper

struct DropZone: NSViewRepresentable {
    @Binding var isDragTargeted: Bool
    let onImportStarted: (Int) -> Void
    let onProgress: (Int, Int) -> Void
    let onDrop: ([ExportedPhoto]) -> Void

    func makeNSView(context: Context) -> DropTargetView {
        let view = DropTargetView()
        view.onFilesDropped = onDrop
        view.onImportStarted = onImportStarted
        view.onProgress = onProgress
        view.onDragEntered = { isDragTargeted = true }
        view.onDragExited  = { isDragTargeted = false }
        return view
    }

    func updateNSView(_ nsView: DropTargetView, context: Context) {
        nsView.onFilesDropped = onDrop
        nsView.onImportStarted = onImportStarted
        nsView.onProgress = onProgress
    }
}
