import SwiftUI
import Photos

// Codable snapshot used for export / import
private struct SettingsExport: Codable {
    var profiles: [BlogProfile]
    var selectedProfileID: UUID?
    var appTheme: String
}

// MARK: - Root Settings (tab container)

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        TabView {
            GeneralTab()
                .tabItem { Label("Blog", systemImage: "doc.text") }

            AppearanceTab()
                .tabItem { Label("Appearance", systemImage: "paintpalette") }

            RemoteAccessTab()
                .tabItem { Label("Remote", systemImage: "ipad") }

            UpdatesTab()
                .tabItem { Label("Updates", systemImage: "arrow.down.circle") }
        }
        .frame(width: 740, height: 560)
    }
}

private struct RemoteAccessTab: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var drafts: PostDraftStore
    @EnvironmentObject private var service: RemoteCurationService
    @State private var address: String?
    @AppStorage("remoteServiceEnabled") private var remoteServiceEnabled = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Remote access").font(.title2)
            Text("Keep Photo Story running on this Mac. Connect from another device through Tailscale Serve.")
            Text("Status: \(service.status)")
            Text("Tailscale address").font(.headline)
            if let address {
                copyRow(address, label: "Copy address")
            } else {
                Text("No /photostory Tailscale Serve address found. Run the command below, then refresh.")
                    .foregroundStyle(.secondary)
            }
            Button("Refresh address") { refreshAddress() }
            Text("Tailscale setup command").font(.headline)
            copyRow(TailscaleServeAddress.command, label: "Copy command")
            if !service.accessCode.isEmpty {
                Text("Access code").font(.headline)
                copyRow(service.accessCode, label: "Copy access code")
                Button("Stop service") { remoteServiceEnabled = false; service.stop() }
            } else {
                Button("Start service") { remoteServiceEnabled = true; service.start(settings: settings, drafts: drafts) }
            }
            Spacer()
        }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .onAppear { refreshAddress() }
    }

    private func copyRow(_ value: String, label: String) -> some View {
        HStack(alignment: .top) {
            Text(value).textSelection(.enabled).font(.system(.body, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(label) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(value, forType: .string)
            }
        }
    }

    private func refreshAddress() {
        DispatchQueue.global(qos: .utility).async {
            let result = TailscaleServeAddress.current()
            DispatchQueue.main.async { address = result }
        }
    }
}

// MARK: - General Tab

private struct GeneralTab: View {
    @EnvironmentObject var settings: AppSettings
    @State private var editingProfileID: UUID? = nil
    @State private var profileToDelete: BlogProfile? = nil
    @State private var importError: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            HSplitView {
                ProfileSidebarPanel(
                    editingProfileID: $editingProfileID,
                    profileToDelete: $profileToDelete
                )
                ProfileDetailPanel(editingProfileID: $editingProfileID)
            }

            Divider()

            Divider()

            PhotosAccessRow()

            Divider()

            HStack(spacing: 8) {
                Button("Export…") { exportSettings() }
                Button("Import…") { importSettings() }
                if let err = importError {
                    Text(err)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .onAppear {
            editingProfileID = settings.selectedProfileID ?? settings.profiles.first?.id
        }
        .confirmationDialog(
            "Delete \"\(profileToDelete?.name ?? "")\"?",
            isPresented: Binding(
                get: { profileToDelete != nil },
                set: { if !$0 { profileToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = profileToDelete?.id {
                    settings.profiles.removeAll { $0.id == id }
                    if settings.selectedProfileID == id {
                        settings.selectedProfileID = settings.profiles.first?.id
                    }
                    editingProfileID = settings.profiles.first?.id
                }
                profileToDelete = nil
            }
            Button("Cancel", role: .cancel) { profileToDelete = nil }
        } message: {
            Text("This cannot be undone.")
        }
    }

    private func exportSettings() {
        let snapshot = SettingsExport(
            profiles: settings.profiles,
            selectedProfileID: settings.selectedProfileID,
            appTheme: settings.appTheme
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "photolog-settings.json"
        panel.prompt = "Export"
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url)
        }
    }

    private func importSettings() {
        importError = nil
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.prompt = "Import"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            let s = try JSONDecoder().decode(SettingsExport.self, from: data)
            settings.profiles = s.profiles
            settings.selectedProfileID = s.selectedProfileID
            settings.appTheme = s.appTheme
            editingProfileID = settings.selectedProfileID
        } catch {
            importError = "Import failed: \(error.localizedDescription)"
        }
    }
}

// MARK: - Profile Sidebar Panel

private struct ProfileSidebarPanel: View {
    @EnvironmentObject var settings: AppSettings
    @Binding var editingProfileID: UUID?
    @Binding var profileToDelete: BlogProfile?

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(settings.profiles) { profile in
                        let isActive = profile.id == (settings.selectedProfileID ?? settings.profiles.first?.id)
                        let isEditing = profile.id == editingProfileID
                        ProfileSidebarRow(
                            profile: profile,
                            isActive: isActive,
                            isEditing: isEditing,
                            onSelect: {
                                editingProfileID = profile.id
                                settings.selectedProfileID = profile.id
                            },
                            onDelete: { profileToDelete = profile }
                        )
                        if profile.id != settings.profiles.last?.id {
                            Divider()
                        }
                    }
                }
            }

            Divider()

            Button {
                let newProfile = BlogProfile(name: "")
                settings.profiles.append(newProfile)
                editingProfileID = newProfile.id
            } label: {
                HStack {
                    Image(systemName: "plus")
                    Text("Add Blog")
                    Spacer()
                }
                .font(.callout)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .frame(minWidth: 160, idealWidth: 200, maxWidth: 240)
    }
}

// MARK: - Profile Sidebar Row

private struct ProfileSidebarRow: View {
    let profile: BlogProfile
    let isActive: Bool
    let isEditing: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isActive ? Color.accentColor : Color.secondary)
                .font(.system(size: 14))

            VStack(alignment: .leading, spacing: 1) {
                Text(profile.name.isEmpty ? "Unnamed" : profile.name)
                    .font(.callout)
                    .lineLimit(1)
                if !profile.blogRoot.isEmpty {
                    Text(profile.blogRoot)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.head)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isEditing ? Color.accentColor.opacity(0.12) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
        .contextMenu {
            Button("Delete", role: .destructive) { onDelete() }
        }
    }
}

// MARK: - Profile Detail Panel

private struct ProfileDetailPanel: View {
    @EnvironmentObject var settings: AppSettings
    @Binding var editingProfileID: UUID?

    @State private var draft = BlogProfile(name: "")
    @State private var isFixingOrientation = false
    @State private var fixOrientationStatus: String?
    @State private var showTaxonomyManager = false

    var body: some View {
        Group {
            if editingProfileID == nil || settings.profiles.isEmpty {
                VStack {
                    Spacer()
                    Text(settings.profiles.isEmpty
                         ? "Click \"+ Add Blog\" to create your first blog profile."
                         : "Select a blog from the list.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {

                        // Name
                        TextField("Blog name", text: $draft.name)
                            .font(.headline)
                            .padding(.bottom, 16)

                        // Blog Root
                        PathRow(label: "Blog Root",
                                placeholder: "/Users/you/blog",
                                path: $draft.blogRoot,
                                onChoose: pickBlogRoot)

                        Divider().padding(.vertical, 10)

                        HStack(alignment: .top, spacing: 0) {
                            Text("Hugo Paths")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.bottom, 6)

                        PathRow(label: "Content",
                                placeholder: "/Users/you/blog/content/posts",
                                path: $draft.contentPath)
                        PathRow(label: "Images",
                                placeholder: "/Users/you/blog/static/images",
                                path: $draft.staticImagesPath)

                        if !draft.blogRoot.isEmpty {
                            Text("Auto-filled from Blog Root. Edit to override.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.bottom, 6)
                        }

                        Divider().padding(.vertical, 10)

                        HStack(alignment: .top, spacing: 0) {
                            Text("Subpath Templates")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("Tokens: YYYY · MM · DD")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 2)
                        }
                        .padding(.bottom, 6)

                        HStack(alignment: .top, spacing: 20) {
                            SubpathField(label: "Content Posts",
                                         placeholder: "e.g. YYYY/MM",
                                         value: $draft.contentSubpath,
                                         previewSuffix: "/slug.md")
                            SubpathField(label: "Static Images",
                                         placeholder: "e.g. YYYY/MM  (leave empty for flat)",
                                         value: $draft.staticImagesSubpath,
                                         previewSuffix: "/")
                        }
                        .padding(.bottom, 10)

                        Divider().padding(.vertical, 10)

                        HStack {
                            SectionLabel("Categories")
                            Spacer()
                            if let info = settings.lastScanInfo {
                                Text(info.displayText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Toggle("Auto-scan", isOn: $draft.autoScanEnabled)
                                .toggleStyle(.checkbox)
                                .font(.caption)
                                .disabled(draft.contentPath.isEmpty)
                            Button(settings.isScanning ? "Scanning…" : "Scan Posts") {
                                settings.triggerScan()
                            }
                            .disabled(draft.contentPath.isEmpty || settings.isScanning)
                        }
                        .padding(.bottom, 4)

                        if draft.knownCategories.isEmpty {
                            Text(draft.contentPath.isEmpty
                                 ? "Set up content path above, then scan."
                                 : "No categories yet. Click \"Scan Posts\" to collect from existing posts.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 4)
                        } else {
                            let categoriesBinding = Binding<[String]>(
                                get: { draft.knownCategories },
                                set: { draft.knownCategories = $0 }
                            )
                            CategoryTagsEditor(categories: categoriesBinding)
                                .padding(.top, 8)
                        }

                        Divider().padding(.vertical, 12)

                        SectionLabel("Tags")
                            .padding(.bottom, 4)

                        Text(draft.knownTags.isEmpty
                             ? (draft.contentPath.isEmpty
                                ? "Set up content path above, then scan."
                                : "No tags yet. Click \"Scan Posts\" to collect from existing posts.")
                             : "\(draft.knownTags.count) tag\(draft.knownTags.count == 1 ? "" : "s") collected")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)

                        Divider().padding(.vertical, 12)

                        SectionLabel("Series")
                            .padding(.bottom, 4)

                        if draft.knownSeries.isEmpty {
                            Text(draft.contentPath.isEmpty
                                 ? "Set up content path above, then scan."
                                 : "No series yet. Click \"Scan Posts\" to collect from existing posts.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 4)
                        } else {
                            let seriesBinding = Binding<[String]>(
                                get: { draft.knownSeries },
                                set: { draft.knownSeries = $0 }
                            )
                            CategoryTagsEditor(categories: seriesBinding)
                                .padding(.top, 8)
                        }

                        Divider().padding(.vertical, 12)

                        HStack {
                            SectionLabel("Taxonomy")
                            Spacer()
                            Button("Manage…") { showTaxonomyManager = true }
                                .disabled(draft.contentPath.isEmpty)
                        }
                        .padding(.bottom, 4)
                        Text("Rename or merge categories, tags, and series across all posts.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.bottom, 4)

                        Divider().padding(.vertical, 12)

                        SectionLabel("Image Export")
                            .padding(.bottom, 6)

                        HStack(spacing: 8) {
                            Text("Max size")
                                .frame(width: 70, alignment: .trailing)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            let isLimited = draft.maxImageDimension != nil
                            Toggle("", isOn: Binding(
                                get: { isLimited },
                                set: { draft.maxImageDimension = $0 ? 1024 : nil }
                            ))
                            .toggleStyle(.checkbox)
                            .labelsHidden()
                            if let dim = draft.maxImageDimension {
                                TextField("px", value: Binding(
                                    get: { dim },
                                    set: { draft.maxImageDimension = max(100, $0) }
                                ), formatter: NumberFormatter())
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 70)
                                Text("px (long edge)")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("No limit")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }

                        HStack(spacing: 8) {
                            Text("Privacy")
                                .frame(width: 70, alignment: .trailing)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Toggle("Strip GPS & device metadata", isOn: $draft.stripEXIF)
                                .toggleStyle(.checkbox)
                                .font(.callout)
                            Spacer()
                        }
                        .padding(.top, 4)

                        HStack(spacing: 8) {
                            Text("Fix old")
                                .frame(width: 70, alignment: .trailing)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Button(isFixingOrientation ? "Fixing…" : "Fix Orientation") {
                                fixOrientation()
                            }
                            .disabled(isFixingOrientation || draft.staticImagesPath.isEmpty)
                            if let status = fixOrientationStatus {
                                Text(status)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.top, 4)

                        Divider().padding(.vertical, 12)

                        HStack {
                            SectionLabel("Custom Frontmatter")
                            Spacer()
                            Button {
                                draft.customFrontmatterFields.append(FrontmatterField(key: "", value: ""))
                            } label: {
                                Image(systemName: "plus")
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.bottom, 4)

                        if draft.customFrontmatterFields.isEmpty {
                            Text("No custom fields. Click + to add a key/value pair that will be appended to every post's frontmatter.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 4)
                        } else {
                            VStack(spacing: 6) {
                                ForEach($draft.customFrontmatterFields) { $field in
                                    HStack(spacing: 6) {
                                        TextField("key", text: $field.key)
                                            .textFieldStyle(.roundedBorder)
                                            .frame(width: 110)
                                        Text(":")
                                            .foregroundStyle(.secondary)
                                        TextField("value", text: $field.value)
                                            .textFieldStyle(.roundedBorder)
                                        Button {
                                            draft.customFrontmatterFields.removeAll { $0.id == field.id }
                                        } label: {
                                            Image(systemName: "minus.circle.fill")
                                                .foregroundStyle(.red.opacity(0.7))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.top, 4)
                        }

                        Divider().padding(.vertical, 12)

                        SectionLabel("Hugo")
                            .padding(.bottom, 6)

                        HStack {
                            Text("Path")
                                .frame(width: 70, alignment: .trailing)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            TextField("hugo  (or absolute path, e.g. /opt/homebrew/bin/hugo)", text: $draft.hugoPath)
                                .textFieldStyle(.roundedBorder)
                                .font(.callout)
                        }
                        Text("Used by the Preview button to launch a local Hugo server.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 2)

                        Divider().padding(.vertical, 12)

                        SectionLabel("Git")
                            .padding(.bottom, 6)

                        Toggle("Auto git commit on Save", isOn: $draft.autoGitCommit)
                            .toggleStyle(.switch)

                        if draft.autoGitCommit {
                            HStack {
                                Text("Message")
                                    .frame(width: 70, alignment: .trailing)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                TextField("Add post: {{title}}", text: $draft.gitCommitTemplate)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.callout)
                            }
                            Text("Use {{title}} for the post title. Runs git add -A, commit, and push in the blog root.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 2)
                        }

                        Spacer(minLength: 24)
                    }
                    .padding(24)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { loadDraft() }
        .onChange(of: editingProfileID) { _ in loadDraft() }
        .onChange(of: settings.isScanning) { scanning in
            if !scanning { loadDraft() }
        }
        .onChange(of: draft) { newDraft in
            guard let idx = settings.profiles.firstIndex(where: { $0.id == newDraft.id }),
                  settings.profiles[idx] != newDraft else { return }
            settings.profiles[idx] = newDraft
        }
        .sheet(isPresented: $showTaxonomyManager) {
            TaxonomyManagerView(contentPath: draft.contentPath)
                .environmentObject(settings)
        }
    }

    private func loadDraft() {
        guard let id = editingProfileID,
              let profile = settings.profiles.first(where: { $0.id == id }) else { return }
        draft = profile
    }

    private func fixOrientation() {
        let path = draft.staticImagesPath
        guard !path.isEmpty else { return }
        isFixingOrientation = true
        fixOrientationStatus = nil
        DispatchQueue.global(qos: .userInitiated).async {
            let fixed = PhotoExporter.fixOrientationInPlace(directory: path) { done, total in
                // progress updates available if needed
                _ = (done, total)
            }
            DispatchQueue.main.async {
                isFixingOrientation = false
                fixOrientationStatus = fixed == 0 ? "All images already correct" : "\(fixed) image\(fixed == 1 ? "" : "s") fixed"
            }
        }
    }

    private func pickBlogRoot() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let fm = FileManager.default
        let oldRoot = draft.blogRoot
        draft.blogRoot = url.path

        let hugoConfig = HugoConfigReader.read(blogRoot: url.path)
        let contentDir = hugoConfig?.contentDir ?? "content"
        let staticDir  = hugoConfig?.staticDir  ?? "static"

        if draft.contentPath.isEmpty || (!oldRoot.isEmpty && draft.contentPath.hasPrefix(oldRoot)) {
            let postPath  = url.path + "/\(contentDir)/post"
            let postsPath = url.path + "/\(contentDir)/posts"
            draft.contentPath = fm.fileExists(atPath: postPath) ? postPath : postsPath
        }
        if draft.staticImagesPath.isEmpty || (!oldRoot.isEmpty && draft.staticImagesPath.hasPrefix(oldRoot)) {
            draft.staticImagesPath = url.path + "/\(staticDir)/images"
        }
    }

}

// MARK: - Appearance Tab

private struct AppearanceTab: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel("Theme")
            HStack {
                Text("Appearance")
                    .frame(width: 110, alignment: .trailing)
                    .foregroundStyle(.secondary)
                Picker("", selection: $settings.appTheme) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
                Spacer()
            }
            .padding(.top, 4)
            Spacer()
        }
        .padding(24)
    }
}

// MARK: - Photos Access Row

private struct PhotosAccessRow: View {
    @State private var status = PHPhotoLibrary.authorizationStatus(for: .readWrite)

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: statusIcon)
                .foregroundStyle(statusColor)
                .frame(width: 16)
            Text(statusLabel)
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer()
            if status != .authorized && status != .limited {
                Button("Grant Access") {
                    Task {
                        await PhotoLibraryDate.requestAuthorization()
                        status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var statusIcon: String {
        switch status {
        case .authorized, .limited: return "checkmark.circle.fill"
        case .denied, .restricted:  return "xmark.circle.fill"
        default:                    return "photo.circle"
        }
    }

    private var statusColor: Color {
        switch status {
        case .authorized, .limited: return .green
        case .denied, .restricted:  return .red
        default:                    return .secondary
        }
    }

    private var statusLabel: String {
        switch status {
        case .authorized: return "Photos access granted — dates read automatically for non-EXIF images"
        case .limited:    return "Photos access limited — some dates may not be detected"
        case .denied:     return "Photos access denied — open System Settings to enable"
        case .restricted: return "Photos access restricted by system policy"
        default:          return "Photos access not granted — enable to fix screenshot dates"
        }
    }
}

// MARK: - Updates Tab

private struct UpdatesTab: View {
    @EnvironmentObject private var checker: UpdateChecker

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SectionLabel("Software Update")

            HStack(spacing: 0) {
                Text("Installed Version")
                    .frame(width: 150, alignment: .trailing)
                    .foregroundStyle(.secondary)
                Text(checker.currentVersion)
                    .padding(.leading, 12)
            }

            HStack(spacing: 0) {
                Text("Release Notes")
                    .frame(width: 150, alignment: .trailing)
                    .foregroundStyle(.secondary)
                Link("cychong47.github.io/PhotoStory", destination: URL(string: "https://cychong47.github.io/PhotoStory/")!)
                    .padding(.leading, 12)
            }

            Divider()

            statusView

            Spacer()
        }
        .padding(24)
        .onAppear { checker.checkForUpdates() }
    }

    @ViewBuilder
    private var statusView: some View {
        switch checker.state {
        case .idle:
            EmptyView()

        case .checking:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Checking for updates…").foregroundStyle(.secondary)
            }

        case .upToDate:
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                Text("Photo Story is up to date.")
                Button("Check Again") { checker.checkForUpdates() }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.accent)
            }

        case .available(let tagName, let downloadURL):
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill").foregroundStyle(Theme.accent)
                    Text("Version \(tagName) is available").fontWeight(.medium)
                }
                if downloadURL.isEmpty {
                    Text("No download asset is attached to this release yet. Check the GitHub releases page.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    Button("Download Update") {
                        checker.downloadAndInstall(downloadURL: downloadURL)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

        case .downloading:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Downloading update…").foregroundStyle(.secondary)
            }

        case .readyToInstall(let newAppURL):
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                    Text("Update ready to install").fontWeight(.medium)
                }
                Text("Photo Story will quit, replace itself, and reopen automatically.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Quit & Install") {
                    checker.installAndRelaunch(from: newAppURL)
                }
                .buttonStyle(.borderedProminent)
            }

        case .error(let message):
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text("Update check failed")
                }
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Try Again") { checker.checkForUpdates() }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.accent)
            }
        }
    }
}

// MARK: - Shared sub-components

private struct SectionLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.headline)
            .padding(.bottom, 8)
    }
}

private struct PathRow: View {
    let label: String
    let placeholder: String
    @Binding var path: String
    var onChoose: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(label)
                .frame(width: 110, alignment: .trailing)
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $path)
                .truncationMode(.middle)
            Button("Choose…") { onChoose != nil ? onChoose!() : pickFolder() }
        }
        .padding(.bottom, 6)
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select"
        if panel.runModal() == .OK, let url = panel.url {
            path = url.path
        }
    }
}

private struct SubpathField: View {
    let label: String
    let placeholder: String
    @Binding var value: String
    let previewSuffix: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $value)
            if !value.isEmpty {
                let resolved = AppSettings.resolveSubpath(value, for: Date())
                Text("→ …/\(resolved)\(previewSuffix)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct CategoryTagsEditor: View {
    @Binding var categories: [String]
    @State private var newText = ""
    @State private var showInput = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 100), alignment: .leading)],
                alignment: .leading,
                spacing: 6
            ) {
                ForEach(categories, id: \.self) { cat in
                    HStack(spacing: 3) {
                        Text(cat).font(.caption)
                        Button {
                            categories.removeAll { $0 == cat }
                        } label: {
                            Image(systemName: "xmark").font(.system(size: 8, weight: .bold))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.15))
                    .cornerRadius(4)
                }
            }
            HStack(spacing: 6) {
                if showInput {
                    TextField("New category", text: $newText)
                        .frame(width: 160)
                        .onSubmit { commitNew() }
                    Button("Add") { commitNew() }
                    Button("Cancel") { showInput = false; newText = "" }
                        .foregroundStyle(.secondary)
                } else {
                    Button("+ Add category") { showInput = true }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                        .font(.caption)
                }
            }
        }
    }

    private func commitNew() {
        let quoteChars = CharacterSet(charactersIn: "\"\'\u{201C}\u{201D}\u{2018}\u{2019}")
        let trimmed = newText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: quoteChars)
        let alreadyExists = categories.contains { $0.lowercased() == trimmed.lowercased() }
        if !trimmed.isEmpty && !alreadyExists {
            categories = (categories + [trimmed]).sorted()
        }
        newText = ""
        showInput = false
    }
}
