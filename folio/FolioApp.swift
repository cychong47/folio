import SwiftUI

@main
struct FolioApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var settings = AppSettings()
    @StateObject private var pendingPost = PendingPost()
    @StateObject private var postDraftStore = PostDraftStore()
    @StateObject private var updateChecker = UpdateChecker()
    @StateObject private var remoteService = RemoteCurationService()

    private var preferredScheme: ColorScheme? {
        switch settings.appTheme {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }

    @AppStorage(Constants.UserDefaultsKeys.lastSeenVersion) private var lastSeenVersion: String = ""
    @AppStorage("remoteServiceEnabled") private var remoteServiceEnabled = false
    @State private var showWhatsNew = false
    @State private var showUpdatePopup = false

    private var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(pendingPost)
                .environmentObject(postDraftStore)
                .environmentObject(updateChecker)
                .onAppear {
                    appDelegate.pendingPost = pendingPost
                    if remoteServiceEnabled {
                        remoteService.start(settings: settings, drafts: postDraftStore)
                    }
                    if lastSeenVersion != currentVersion &&
                       WhatsNewView.hasContent(since: lastSeenVersion) {
                        showWhatsNew = true
                    } else {
                        lastSeenVersion = currentVersion
                    }
                }
                .sheet(isPresented: $showWhatsNew) {
                    WhatsNewView(
                        currentVersion: currentVersion,
                        sinceVersion: lastSeenVersion
                    ) {
                        lastSeenVersion = currentVersion
                        showWhatsNew = false
                    }
                }
                .sheet(isPresented: $showUpdatePopup) {
                    UpdatePopupView(checker: updateChecker) {
                        showUpdatePopup = false
                    }
                }
                .preferredColorScheme(preferredScheme)
        }
        .defaultSize(width: 800, height: 430)

        WindowGroup("Post Editor", id: "post-editor", for: UUID.self) { $draftID in
            if let draftID, let draft = postDraftStore.draft(for: draftID) {
                PostEditorWindowView(draftID: draftID, draft: draft)
                    .environmentObject(settings)
                    .environmentObject(postDraftStore)
                    .environmentObject(updateChecker)
                    .frame(minWidth: 800, minHeight: 500)
                    .preferredColorScheme(preferredScheme)
            } else {
                Text("Post draft is no longer available.")
                    .frame(width: 360, height: 160)
            }
        }

        Settings {
            SettingsView()
                .environmentObject(settings)
                .environmentObject(updateChecker)
                .environmentObject(postDraftStore)
                .environmentObject(remoteService)
                .preferredColorScheme(preferredScheme)
        }
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Photo Story") {
                    let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
                    NSApp.orderFrontStandardAboutPanel(options: [
                        .applicationVersion: version,
                        .version: BuildInfo.commitHash
                    ])
                }
            }
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") {
                    updateChecker.checkForUpdates()
                    showUpdatePopup = true
                }
            }
        }
    }
}

// MARK: - AppDelegate

class AppDelegate: NSObject, NSApplicationDelegate {
    var pendingPost: PendingPost?

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == Constants.urlScheme {
            loadPendingPost()
        }
    }

    func loadPendingPost() {
        guard let post = pendingPost else { return }
        do {
            let photos = try SharedContainerService.loadExportedPhotos()
            guard !photos.isEmpty else { return }
            DispatchQueue.main.async {
                post.photos = photos
                let firstDate = photos.first?.exifDate ?? Date()
                if post.slug.isEmpty {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd"
                    post.slug = formatter.string(from: firstDate)
                }
                post.markdownBody = MarkdownGenerator.initialBody(photos: photos)
            }
        } catch {
            print("[Photolog] Failed to load pending post: \(error)")
        }
    }
}
