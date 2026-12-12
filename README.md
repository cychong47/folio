# Photo Story

A native macOS app for creating [Hugo](https://gohugo.io/) blog posts from photos.
Drag photos from Photos.app or Finder, write a post in the split-view editor, and save directly to your Hugo site repo.

---

## Features

- **Companion CLI** — run `photostory` to retrieve the remote access code, inspect versions and browser sessions, and update either app from a remote shell while retaining remote-service settings
- **Settings shortcuts and remote sharing** — open Settings from the main or curation toolbar, copy the iPad access code and Tailscale address, and serve the interface under `/photostory/`
- **iPad remote curation** — access the running Mac app over Tailscale to browse photo events, select photos, and create and edit shared drafts

- **Drag & drop from Photos.app or Finder** — uses `NSFilePromiseReceiver` to handle Photos.app drags
- **Welcome action launcher** — the start window presents Drag Photos, New Post, Browse Posts, and Curate Photos as large icon tiles for faster first-step selection
- **Compact welcome window** — the start window opens shorter around the large action tiles while work modes keep a roomier editor-sized minimum
- **Welcome window size restoration** — returning to or relaunching the welcome screen restores a compact size that still leaves room for the Photos access banner
- **Photo Story branding** — consistent app and CLI names with compatibility for existing Photolog installations
- **Video file support** — drag `.mp4`, `.mov`, or `.webm` files from Finder; inserts a Hugo `{{< video >}}` shortcode and copies the file to the static directory on save
- **EXIF date prefix** — filenames derived from `DateTimeOriginal` (e.g. `2026-03-05-IMG_1234.jpg`)
- **EXIF timezone preservation** — photo curation and drag-and-drop import share the same EXIF parser for separated offsets, subsecond fields, and inline timezone offsets; curation prefers original/base Photos resources, shows selected-event timestamp and date-filter diagnostics, uses original metadata GPS as a fallback when PhotoKit omits location, trusts camera-local EXIF time when GPS is absent, supports a manual UTC offset for no-GPS/no-timezone Photos, and falls back to Photos' own date only when EXIF is missing or GPS-assumed EXIF conflicts with Photos
- **Camera model display** — curation thumbnails and detail views show the parsed camera make/model immediately after each photo timestamp
- **Autosaved post drafts** — separate editor-window drafts persist unsaved post metadata and selected photo references so the latest draft can be resumed after restart or update
- **Post save completion** — separate editor windows close after a successful Save and optional Git push; the main editor shows a dismissible confirmation
- **Split-view post editor** — markdown editor on the left, with a right-side panel that switches between live text+image Preview and Revise writing checks
- **Revise writing panel** — run grouped local writing checks for Korean spelling corrections, repeated words, long sentences, and missing image alt text, then apply or ignore individual suggestions
- **Preview filename captions** — the post editor preview shows each media filename below its rendered image or video placeholder for editing reference only
- **External editor live reload** — body text refreshes automatically when the post file is modified in an external editor (VSCode, Neovim, etc.)
- **Hugo frontmatter** — auto-generated with title, date, categories, and image references
- **Live slug** — filename slug auto-generated from title and kept in sync as you type
- **Title validation** — Save is blocked with a red-bordered title field when title is left empty
- **Subpath templates** — `YYYY/MM/DD` tokens for date-based content and image directories
- **Categories & tags management** — scan existing posts to collect categories and tags; pick or add inline in the editor via suggestion menu
- **Image URL preview** — live preview of the effective image URL in Settings
- **Import progress indicator** — frosted-glass overlay with progress bar during photo import
- **Duplicate photo prevention** — same filename dropped twice is silently ignored
- **Image file permissions** — copied images set to `0644` so web servers (nginx) can serve them
- **Multi-blog profiles** — manage multiple Hugo sites; each profile has its own paths, subpath templates, categories, and custom frontmatter fields; switch active blog in the post editor
- **Custom frontmatter fields** — define extra key/value pairs per profile (e.g. `author`, `description`) appended to every post's frontmatter
- **Image resize cap** — set a max long-edge dimension per profile; images are downscaled on export to keep the Hugo site lean
- **EXIF metadata stripping** — GPS coordinates and device info are removed from images on export by default to protect user privacy
- **Settings export / import** — transfer all profiles and configuration to another Mac via a JSON file
- **Theme switcher** — System / Light / Dark, fully adaptive warm-cream / dark-charcoal palette
- **Tabbed Settings window** — General (master-detail) and Appearance tabs; categories management merged into the General detail panel
- **Quit on window close** — closing the main window also dismisses Settings and quits the app
- **Post list view** — "Browse Posts" on the welcome screen lists all existing posts in the content directory sorted by date with date, draft, series, and category metadata; select any post to re-edit it in a separate editor window while Browse stays open
- **Auto git commit on Save** — per-profile toggle in Settings; runs `git add -A && git commit && git push` in the blog root after each Save; commit message template supports `{{title}}`
- **Save-before-preview** — Preview saves the current draft locally without git automation before starting Hugo and opening the post in the browser
- **Taxonomy manager** — Settings → General → Manage…; lists all categories, tags, and series with post counts; rename a term or merge two terms across every post in the content directory
- **Photo Curation Workspace** — scan a vacation photo folder (`⌘K`); Photos-library curation prefers original/base asset resources for metadata, shows camera make/model next to each photo timestamp, shows the selected event's resource plus timestamp and date-filter decisions in the sidebar, submits explicit `yyyy-MM-dd` date fields, can apply a manual UTC offset to no-GPS/no-timezone Photos, uses capture-local date and time from separated EXIF offsets, subsecond EXIF fields, inline EXIF offsets, GPS-derived timezones from PhotoKit or original metadata, camera-local EXIF when GPS is absent, or Photos' own date when EXIF is missing, sorts and numbers event rows by the displayed capture time, uses the visible event day for created post filenames, and keeps the date range editable from the curation toolbar
- **Curation filename visibility** — curation grid thumbnails show each photo filename so large selections can be checked without opening every preview
- **Curation filename stability** — curation thumbnails use filenames captured during ingestion instead of querying Photos resources during rendering
- **Curation image subpaths** — curated-photo posts and photo-only exports write selected images and markdown URLs under the configured Static image subpath template such as `YYYY/MM`
- **Curation post save reliability** — posts created from already-exported curation photos save without deleting or recopying the selected image files
- **Curation event switching stability** — thumbnail location lookups use a concurrency-safe geocode cache so switching between GPS-heavy events does not crash the app
- **Date-range curation map** — curation map mode can show either the selected event or every GPS-tagged photo in the loaded date range, and range pins jump back to the matching event photo
- **Main editor draft recovery** — drag-and-drop and New Post drafts are autosaved so unfinished photo selections and markdown can be resumed after app restart or update
- **Street-level curation locations** — GPS photo labels prefer landmarks, street names, neighborhoods, city, and state when Apple reverse geocoding provides them
- **Photos-only curation export** — `⌘E` exports selected event photos without creating a post, applying blog resize/EXIF settings and prompting for a blog only when configured resize caps differ
- **Spacebar curation selection** — press Space in the curation grid or preview window to select or unselect the focused photo
- **Posts from multiple events** — select photos in several events and create one post; the action bar shows the total and can clear all selections
- **Capture-local event ordering** — curation clusters and displays event photo ranges with the same capture-local time order shown in the UI
- **Stable Photos date picker** — the Photos-library date range window keeps no-location timezone controls visible so helper text is not hidden behind an expanding Advanced section
- **Photo date quick picks** — the compact Photos-library date range window shows Recent Posts as a drop-down menu beside Recent Photo Browses, so a post date or previous browse range can fill the date fields
- **Smarter event suggestions** — event generation compares GPS movement against each event's running location center and caps auto-events at 4 hours so long photo chains do not merge a whole day
- **Keyboard shortcuts** — `⌘N` New Post or Create Post in curation, `⌘E` Export Photos in curation, Space toggles curation photo selection, `⌘B` Browse Posts, `⌘K` Curate Photos, `⌘S` Save
- **Check for Updates** — Photo Story menu bar item; shows a popup with update status and a one-click Download button when a new version is available
- **OTA updates** — Settings → Updates downloads the PhotoStory repository's app release, validates and extracts it, then offers installation and relaunch; Release Notes opens the renamed Pages site
- **What's New sheet** — shown automatically on first launch of each new version; lists changes since the last-seen version

---

## Usage

### 1. Configure Settings

Open **Settings** (`⌘,`) → **General** before first use. Create a blog profile for each Hugo site.

**Profile fields:**

| Field | Description | Example |
|-------|-------------|---------|
| **Name** | Friendly label for this blog | `sosa0sa` |
| **Blog Root** | Root of your Hugo site; auto-fills Content and Images paths below | `/Users/you/blog` |
| **Content** path | Hugo content/posts directory | `/Users/you/blog/content/posts` |
| **Images** path | Hugo static/images directory | `/Users/you/blog/static/images` |
| **Content subpath** | Date-based subdirectory template for posts | `YYYY/MM` → `2026/03` |
| **Images subpath** | Date-based subdirectory template for images | `YYYY/MM` → `2026/03` |

**Subpath tokens:** `YYYY` (4-digit year), `MM` (2-digit month), `DD` (2-digit day).
Leave a subpath empty to put all files flat in the root directory.

The image URL prefix (used in markdown `![]()` references) is automatically derived from the blog root and images path — no manual configuration needed.

**Categories — Scan Posts:** In Settings → **General**, select a blog profile and click **Scan Posts** to collect all existing `categories:` values from that profile's Hugo markdown files. Re-scan any time after adding posts outside the app.

**Transferring settings to another Mac:**

- **Export Settings…** — saves all profiles to a `photolog-settings.json` file you can copy anywhere.
- **Import Settings…** — restores all profiles from a previously exported JSON file.

---

### 2. Import Photos

Drag photos from **Photos.app** or **Finder** and drop them onto the app window.

- Photos are copied to a staging area while you compose the post.
- EXIF `DateTimeOriginal` is read from each photo to derive the date prefix.
- Filenames are normalised: `2026-03-05-IMG_1234.jpg`
- Duplicate photos (same filename) are ignored if dropped again.
- A progress bar is shown during import.

---

### 3. Write the Post

The editor opens automatically once photos are imported.

| Field | Description |
|-------|-------------|
| **Title** | Post title. Also auto-generates the filename slug. |
| **Filename** | `YYYY-MM-DD-slug.md` — the date prefix comes from the first photo's EXIF date. Edit the slug part freely. |
| **Categories** | Pick from known categories (populated by Scan Posts) or add a new one inline. Selections are reflected in the frontmatter immediately. |

The **left pane** is a plain-text markdown editor pre-filled with Hugo frontmatter and image references.
The **right pane** switches between Preview and Revise. Preview renders text and media in document order with filenames for editing reference; Revise groups local writing checks by category and lets you apply or ignore specific suggestions.

The staging folder location is shown above the photo list — click the arrow button to reveal it in Finder.

---

### 4. Save and Preview

Press **Save** (`⌘S`) to:

1. Copy photos from the staging area to `{staticImagesPath}/{resolvedSubpath}/`
2. Write the markdown file to `{contentPath}/{resolvedSubpath}/YYYY-MM-DD-slug.md`
3. Optionally run `git add -A`, `git commit`, and `git push` when Auto git commit on Save is enabled

Press **Preview** to save the current draft locally without git automation, start the configured Hugo server if needed, and open the saved post in your browser.

Press **Reset** to discard the current post and delete staged files.

---

### 5. Deploy

Run Hugo and copy the output to your server as usual:

```bash
cd /path/to/your/hugo/site
hugo
rsync -av public/ user@server:/var/www/html/
```

---

### iPad access over Tailscale

Keep Photo Story open on the Mac and grant it Photos access. In **Settings → Remote**, start the service and copy its access code. The service listens only on `127.0.0.1:8768`; copy and run the Tailscale setup command shown in Remote settings to make it available at `/photostory/` on your private tailnet. Refresh the address in Remote settings, copy it, and open it in a browser. Enter the access code, which changes whenever the service restarts.

Choose a date range, scan, select photos from one or more events, and create a draft. Edit its title and Markdown on the iPad or resume it in the Mac app. Creating a draft exports its selected photos using the active blog profile; final post saving and publishing are performed in the Mac app. A single shared web curation session is supported. The page reports service loss after it loads; if the Mac service is stopped before the first visit, Safari displays its own connection error. To disable only this proxy, run `tailscale serve --https=443 --set-path=/photostory off`.

### Companion CLI

Download and install the standalone CLI on the Mac, including over SSH:

```sh
mkdir -p ~/.local/bin
curl -fL https://github.com/cychong47/PhotoStory/releases/latest/download/photostory -o ~/.local/bin/photostory
chmod +x ~/.local/bin/photostory
test -e ~/.local/bin/photolog || ln -s photostory ~/.local/bin/photolog
```

Add `~/.local/bin` to your shell's `PATH`, or use the full path. Existing `photolog` commands continue to work. The app release also includes the CLI at `Photolog.app/Contents/MacOS/photostory`; use a standalone copy for self-updates.

If you already have `~/.local/bin/photolog`, add the new command without replacing it:

```sh
test -e ~/.local/bin/photostory || ln -s photolog ~/.local/bin/photostory
```

```sh
photostory version       # CLI and running or installed app versions
photostory auth          # current remote access code
photostory stats         # draft, scan, and session counts
photostory sessions      # browser-tab sessions and estimated durations
photostory update app    # download and replace the installed Mac app, then reopen it
photostory update cli    # update the standalone CLI from the latest app release
```

Run these commands as the same macOS user who runs Photo Story, including over SSH. The app must be updated and the Remote service started once from Settings before `auth`, `stats`, and `sessions` are available. When `photostory update app` detects an existing running remote service, it carries that enabled state forward. The app then remembers that the service was enabled and restarts it when it reopens. An older running version cannot supply its current code to the new CLI. The access code and runtime counters are kept in an owner-only local file while the service runs; no administrative endpoint is exposed on the web server. Do not share the code.

To update remotely, connect to the Mac through SSH on your tailnet, then run:

```sh
ssh <mac-user>@<mac-tailscale-hostname>
photostory update app
photostory auth
```

If `photostory` is not on your `PATH`, use `/Applications/Photolog.app/Contents/MacOS/photostory` instead. The update command asks the app to quit normally; if an open dialog prevents it from quitting, the update is cancelled and the installed app is preserved.

Statistics cover saved drafts, events and photos in the current scan, and successful remote scans, remote-created drafts, and browser sessions since service start. Each authenticated browser tab sends heartbeats; a session is considered inactive after 45 seconds, and its estimated duration ends at its last heartbeat. Browser sleep or network loss can shorten that estimate. Counts reset when the service restarts, and at most 1,000 recent tab records are retained. Updates use the official GitHub release over HTTPS and verify the app bundle's identity and code-signature consistency; the project releases use ad-hoc signing rather than a verified publisher signature.

## Configuration Storage

Settings are stored in **macOS UserDefaults** as a `.plist` file — no SQLite, no custom file format.

**File location:**
```
~/Library/Group Containers/group.com.folio.app/Library/Preferences/group.com.folio.app.plist
```

**Inspect from Terminal:**
```bash
defaults read group.com.folio.app
```

**Keys stored:**

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `contentPath` | String | `""` | Hugo content/posts directory path |
| `staticImagesPath` | String | `""` | Hugo static/images directory path |
| `imageURLPrefix` | String | `/images` | URL prefix for markdown image references |
| `contentSubpath` | String | `YYYY/MM` | Subpath template under contentPath |
| `staticImagesSubpath` | String | `""` | Subpath template under staticImagesPath |
| `knownCategories` | [String] | `[]` | Categories collected from existing posts |

**Why App Group UserDefaults?**
The preference suite `group.com.folio.app` was designed to be shared between the main app and a Share Extension (so both targets can read the same settings). The data lands in `~/Library/Group Containers/` rather than the standard `~/Library/Preferences/`.

---

## Building

The project uses [xcodegen](https://github.com/yonaskolb/XcodeGen) to generate the `.xcodeproj`.

### GitHub Actions (recommended)

Push to `main` — the [build workflow](.github/workflows/build.yml) runs automatically on a macOS runner, builds the app unsigned, and uploads `Photolog.zip` as a downloadable artifact.

1. Go to **Actions** → latest **Build Photolog** run → **Artifacts** → download `Photolog.zip`
2. Unzip and move `Photolog.app` to `/Applications`
3. On first launch macOS may block the app. Go to **System Settings → Privacy & Security** and click **Open Anyway**, or run:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Photolog.app
   ```

### Local (no Xcode required)

```bash
# Download xcodegen
mkdir -p /tmp/xcodegen_bin
curl -L https://github.com/yonaskolb/XcodeGen/releases/latest/download/xcodegen.zip \
  -o /tmp/xcodegen.zip
unzip /tmp/xcodegen.zip -d /tmp/xcodegen_bin

# Generate project and build
/tmp/xcodegen_bin/xcodegen/bin/xcodegen generate
xcodebuild -project Photolog.xcodeproj -scheme Photolog \
  -configuration Release CODE_SIGNING_ALLOWED=NO \
  -derivedDataPath build
```

---

## Project Structure

```
blogger/
├── project.yml                          # xcodegen configuration
├── .github/workflows/build.yml          # GitHub Actions CI build
├── Shared/
│   └── Constants.swift                  # App Group ID, URL scheme, UserDefaults keys
├── folio/                               # Main app target
│   ├── FolioApp.swift                   # App entry point, URL scheme handler
│   ├── ContentView.swift                # Root view (editor or welcome screen)
│   ├── Models/
│   │   ├── AppSettings.swift            # UserDefaults-backed settings (ObservableObject)
│   │   └── PendingPost.swift            # In-memory post state (ObservableObject)
│   ├── Views/
│   │   ├── PostEditorView.swift         # Split-view markdown editor + photo gallery
│   │   ├── SettingsView.swift           # Preferences window
│   │   ├── WelcomeView.swift            # Drop zone shown before photos are imported
│   │   └── DropTargetView.swift         # NSView subclass handling drag-and-drop
│   └── Services/
│       ├── PhotoExporter.swift          # EXIF reading, filename generation, file copy
│       ├── MarkdownGenerator.swift      # Frontmatter + markdown assembly + file write
│       ├── CategoryScanner.swift        # Scans .md files to extract categories
│       ├── SlugGenerator.swift          # String → URL-safe slug
│       └── SharedContainerService.swift # App Group container read/write helpers
└── FolioShareExtension/                 # Share Extension target (Photos.app integration)
    ├── ShareViewController.swift
    └── Info.plist
```

---

## Generated Frontmatter

```yaml
---
title: "My Post Title"
date: "2026-03-07T14:05:00+09:00"
draft: false
categories: ["Vancouver"]
tags: []
---

![](/images/2026/03/2026-03-07-photo1.jpg)
![](/images/2026/03/2026-03-07-photo2.jpg)
```
