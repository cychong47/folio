---
layout: default
title: Release Notes
description: What's new in each version of Folio for macOS
---

# Folio for macOS

A native macOS app for creating [Hugo](https://gohugo.io/) blog posts from photos.
Drag photos from Photos.app or Finder, write a post in the split-view editor, and publish directly to your Hugo site via the GitHub API.

**[View all features →](features)**   &nbsp;|&nbsp;   **[Download latest release →](https://github.com/cychong47/folio/releases/latest)**

---

# Release Notes

<!-- AUTO-GENERATED below this line — edit HISTORY.md instead -->

### v1.21.72

- Release Notes link — open the GitHub Pages site at its renamed PhotoStory address

---

### v1.21.71

- GitHub repository rename — use PhotoStory release and issue URLs while retaining compatibility with the former repository path

---

### v1.21.70

- CLI app updates — wait for the app to quit using its event loop and preserve remote-service settings without a UserDefaults suite warning

---

### v1.21.69

- Bundled CLI name — use photostory for the app's CLI executable while retaining compatibility with older updaters

---

### v1.21.68

- Photo Story naming — consistent app and CLI names, with existing Photolog commands and data retained

---

### v1.21.67

- Settings buttons and remote access — open Settings from the main and curation toolbars and use device-neutral remote access labels

---

### v1.21.66

- App update reliability — release archives contain the actual Mac app and a separately named CLI, and the updater checks downloads before extraction

---

### v1.21.65

- Companion CLI — retrieve the remote access code, inspect versions and session statistics, and update the Mac app or CLI from releases

---

### v1.21.64

- Settings access and remote sharing — open Settings from the main and curation windows, copy connection details, and serve iPad access under /photostory/

---

### v1.21.63

- iPad photo curation — browse Mac Photos events over Tailscale, select photos, and create and edit shared post drafts

---

### v1.21.62

- Posts from multiple events — select photos across curation events and create one post with sections in event order; the action bar shows the total and clears all selections

---

### v1.21.61

- Post publishing workflow — separate editor windows close after a successful save and optional Git push, and the curation action bar can deselect all photos in the current event

---

### v1.21.60

- Photo date range window sizing — the quick-pick date range picker is more compact now that Recent Posts is a menu, reducing empty headroom above and below the form

---

### v1.21.59

- Photo date recent posts menu — Recent Posts in the Photos date range picker is now a drop-down menu instead of a visible list

---

### v1.21.58

- Photo date range actions visibility — the quick-pick date range picker now opens wider and taller so the Cancel and Load Photos buttons remain visible

---

### v1.21.57

- Photo date quick pick presentation — Recent Posts now appear on the first Curate Photos click and the quick-pick columns have more spacing for clearer scanning

---

### v1.21.56

- Photo date quick pick layout — Recent Posts and Recent Photo Browses now use compact single-line rows with the date or range detail aligned on the right so five items remain visible

---

### v1.21.55

- Photo date quick picks — the Photos date range picker now shows side-by-side Recent Posts and Recent Photo Browses so users can choose a range from editing context or restore a previous browse

---

### v1.21.54

- Revise suggestion organization — local writing checks now include more conservative Korean spelling corrections, group findings by category, and let users ignore individual suggestions during the current review

---

### v1.21.53

- Editor right-panel tabs — Preview and Revise now share the right side of the post editor so grammar review does not squeeze the markdown editor into a three-pane layout

---

### v1.21.52

- Revise writing sidebar — post editor now includes a local writing review panel for Korean spelling corrections, repeated words, long sentences, and missing image alt text

---

### v1.21.51

- Main editor draft recovery — drag-and-drop and New Post drafts are now autosaved through the draft store so unfinished photo selections and markdown can be resumed after app restart or update

---

### v1.21.50

- Date-range curation map — map mode can now switch between the selected event and the full loaded date range, with range pins jumping back to the matching event photo

---

### v1.21.49

- Post save confirmation — successful Save now keeps the editor visible, shows a dismissible auto-hiding “Post saved successfully” confirmation, and removes the editor draft only after the post editor window closes

---

### v1.21.48

- Street-level curation locations — reverse-geocoded photo labels now prefer landmarks, street names, neighborhoods, city, and state instead of only showing coarse city/state labels

---

### v1.21.47

- Welcome access banner visibility — the compact welcome window now leaves enough vertical room for the Photos Grant Access message and button

---

### v1.21.46

- Curation filename stability — curation thumbnails now use filenames captured during ingestion instead of querying Photos resources during SwiftUI rendering, preventing crashes after fetching photos
- Welcome window size restoration — returning to or relaunching the welcome screen now restores the compact welcome size instead of reusing the larger curation window size

---

### v1.21.45

- Curation event switching stability — thumbnail location lookups now use an actor-backed geocode cache, preventing crashes caused by concurrent cache mutation when selecting later events

---

### v1.21.44

- Autosaved post drafts — editor windows now persist unsaved draft metadata and selected photo references so the latest draft can be resumed after app restart or update
- Curation filename visibility — curation grid thumbnails now show each photo filename, making large manual selections easier to verify before creating a post

---

### v1.21.43

- Curation post save reliability — saving a post created from already-exported curation photos no longer deletes the first image before copying, preventing missing-file errors such as `IMG_3469.jpg` on Save

---

### v1.21.42

- Preview filename captions — the post editor preview now shows each media filename below its rendered image or video placeholder so authors can locate the matching markdown reference without changing saved post content

---

### v1.21.41

- Compact welcome window — the start window now opens shorter around the large action tiles while editor, browse, and curation modes keep the taller working minimum

---

### v1.21.40

- Curation image subpaths — posts and photo-only exports created from curated photos now write images and markdown links using the configured Static image subpath template such as `YYYY/MM`

---

### v1.21.39

- Welcome action launcher — the start window now presents Drag Photos, New Post, Browse Posts, and Curate Photos as large icon tiles with clearer labels instead of inline text links

---

### v1.21.38

- Spacebar curation selection — photo curation grid and preview now toggle the focused or previewed photo selection with Space for faster keyboard-driven review
- Capture-local event ordering — curation now clusters, ranges, and displays event photos with the same capture-local ordering key, preventing a later timestamp in one event from appearing before an earlier timestamp in the next event

---

### v1.21.37

- Timestamp handling audit cleanup — drag-and-drop photo imports now reuse the curation EXIF parser for fractional and offset timestamps, curation markdown headers use the event timezone, and an unused legacy Photos scanner with stale creation-date-only logic was removed

---

### v1.21.36

- GPS-backed curation timezone repair — Photos-library HEIC scans now read GPS coordinates from original metadata when PhotoKit omits location and use the capture-location timezone when EXIF offset metadata conflicts, preventing valid midday travel photos from displaying as early-morning events

---

### v1.21.35

- Photos-only curation export — Cmd+E now exports selected event photos using blog image settings, prompts for a blog only when resize caps differ, and Cmd+N creates a post from the selection

---

### v1.21.34

- Stable date range picker layout — no-location timezone controls are now always visible in the Photos date range window, avoiding Advanced-section height changes and hidden helper text

---

### v1.21.33

- Series in Browse Posts — post rows now show a Series chip when the selected post has series frontmatter

---

### v1.21.32

- Browse-preserving post editing — selecting a post from Browse Posts now opens it in a separate editor window so the browse list remains available, and curation uses Create Post wording consistently

---

### v1.21.31

- Single editor publish action — removed the redundant Publish button and GitHub publish settings so Save is the commit/push path, while Preview now saves locally before opening Hugo

---

### v1.21.30

- Camera model in curation photo timestamps — thumbnail and detail views now show the parsed camera make/model immediately after each photo timestamp
- Event-local post dates from curation — posts created from curation now use the event's displayed capture-local day for the draft date and `.md` filename prefix

---

### v1.21.29

- Manual no-location camera timezone — Photos-library range selection can apply a UTC offset to no-GPS photos that have EXIF capture time but no EXIF timezone, with diagnostics showing `exif:manual-offset`

---

### v1.21.28

- No-GPS camera-local EXIF time — Photos-library curation now trusts timezone-less EXIF camera time when GPS is absent, using Photos creation date only when EXIF is missing or GPS-assumed EXIF conflicts with Photos

---

### v1.21.27

- Explicit curation date entry — Photos-library range selection now submits the visible `yyyy-MM-dd` date fields instead of relying on compact picker instants, preventing a selected March 15 scan from being sent as March 14

---

### v1.21.26

- Curation date selection clarity — the welcome screen now separates new Photos-library scans from resuming an existing curation session, and the date picker echoes the exact selected range before loading

---

### v1.21.25

- Curation date-filter diagnostics — Photos-library metadata rows now include the selected date range, computed capture day, selection timezone, and applied timezone so no-GPS filter decisions can be audited directly from the curation sidebar

---

### v1.21.24

- No-GPS Photos date display rollback — ambiguous Photos-library JPEGs that fall back to `PHAsset.creationDate` no longer inherit the curated batch timezone, preventing selected March 15 photos from displaying as March 14

---

### v1.21.23

- Inferred display timezone for no-GPS Photos dates — ambiguous Photos-library JPEGs that fall back to `PHAsset.creationDate` now display event, thumbnail, and detail times in the dominant timezone from the curated batch instead of the Mac timezone when nearby assets provide timezone evidence

---

### v1.21.22

- Divergent GPS-assumed EXIF timestamps — Photos-library curation now falls back to Photos' own date when timezone-less EXIF plus GPS timezone disagrees with `PHAsset.creationDate`, preventing phantom early-morning event and thumbnail times

---

### v1.21.21

- Ambiguous Photos timestamp fallback — Photos-library curation now uses `PHAsset.creationDate` when EXIF has no timezone and no GPS-derived timezone, matching Photos.app for timezone-less JPEGs, and the sidebar metadata diagnostic now follows the selected event instead of showing an unrelated excluded scan row

---

### v1.21.20

- Curation metadata diagnostics and resource preference — Photos-library scans now prefer original/base photo resources for EXIF and show the selected resource, parsed EXIF timestamp, timezone, and final filter decision in the curation sidebar to diagnose remaining Photos metadata mismatches

---

### v1.21.19

- Original asset-resource metadata for curation — Photos-library scans now read EXIF from the original `PHAssetResource` temp file, preserving separate `OffsetTimeOriginal` and `SubSecTimeOriginal` values from HEIC originals instead of relying on rendered PhotoKit image data

---

### v1.21.18

- Original PhotoKit metadata for curation — Photos-library scans now request original high-quality image data for metadata so HEIC assets retain `OffsetTimeOriginal` and filter/display by the camera capture timezone instead of proxy fallback dates

---

### v1.21.17

- Inline EXIF timezone timestamps — curation now parses `DateTimeOriginal` values that contain the timezone offset inline, preventing Photos-library items such as `2026:03:14 12:01:40.217-07:00` from falling back to the Mac timezone

---

### v1.21.16

- Fractional EXIF capture timestamps — curation now parses sub-second EXIF timestamps with timezone offsets so Photos-library events display the original capture-local time instead of falling back to the Mac timezone

---

### v1.21.15

- Sequential curation event labels — generated event names are now renumbered after sidebar sorting so Event 1, Event 2, and later events follow the visible capture-time order

---

### v1.21.14

- Capture-local curation ordering — Photos-library EXIF timestamps without offsets now use GPS-derived timezones before parsing, and event rows sort by the same capture-local time shown in the sidebar

---

### v1.21.13

- Event navigator timestamps — curation event rows now show capture-local date plus hour and minute under the event title

---

### v1.21.12

- Capture-local event dates — curation event rows now format event dates in the first photo's capture timezone so events match the photo dates shown in the grid and detail views

---

### v1.21.11

- Side-by-side curation date fields — Photos-library date range picker now places From and To dates in one row so the From calendar popover no longer hides the To input

---

### v1.21.10

- Location-timezone curation filtering — Photos-library date ranges now use GPS-derived timezone when EXIF offset is missing, preventing next-day displayed photos from leaking into a selected day

---

### v1.21.9

- Editable curation date range — curation toolbar calendar action now reopens the current Photos-library date range for updates without returning to the start screen

---

### v1.21.8

- Capture-date curation filtering — Photos-library date ranges now filter by the same capture-local date shown in curation, preventing previous-day timezone captures from appearing in a selected day
- Curation mode switch clarity — curation's Back button is now labelled "Start" and the in-panel action uses "Create Post" so users can return to the start screen for drag-and-drop posts without losing curation state

---

### v1.21.7

- Curation creates posts in separate editor windows — "Create Post" now opens a new post editor window while keeping the photo curation workspace open for repeated post creation from different selections

---

### v1.21.6

- Fix map camera icon tumbling without MapKit annotations — curation map now renders photo camera pins in an AppKit overlay above `MKMapView`, keeping icons upright while MapKit handles only map tiles and coordinate conversion

---

### v1.21.5

- Fix persistent map camera icon tumbling — curation map pins now use plain `MKAnnotationView` bitmap camera icons instead of MapKit marker glyphs, removing marker-level animation

---

### v1.21.4

- Fix map camera icon tumbling for native annotations — curation map now uses `MKMapView` with `MKMarkerAnnotationView` camera pins instead of SwiftUI `MapAnnotation`, eliminating SwiftUI annotation transforms

---

### v1.21.3

- Fix map camera icon tumbling — map pins now disable annotation animation, avoid Button press transforms, and restrict the map to pan/zoom interactions so camera icons stay upright

---

### v1.21.2

- Fix Photos-library curation timestamps — PhotoKit ingestion now reads original image metadata and preserves EXIF `OffsetTimeOriginal`, so no-GPS Photos assets sort and display against the same capture timezone as folder-scanned images

---

### v1.21.1

- Fix curation timestamp display and ordering — folder-scanned photos now keep EXIF `OffsetTimeOriginal` for thumbnail/detail timezone display, and the grid defensively sorts assets by capture timestamp

---

### v1.21.0

- Event duration cap — auto-clustering now splits events once a photo chain spans more than 4 hours, preventing morning and evening photos from staying together just because each adjacent gap is under 90 minutes

---

### v1.20.9

- Fix no-GPS photo timestamps — EXIF `OffsetTimeOriginal` is now honored when parsing `DateTimeOriginal`, so exported or folder-scanned photos without GPS keep the correct capture instant

---

### v1.20.8

- Smarter event suggestions — photo clustering now anchors spatial splits to each event's running GPS centroid and keeps manual Both-mode splits from breaking up long stops without movement

---

### v1.20.7

- Rename app to Photolog — app display name, product name, build artifact, and public documentation now use the Photolog brand

---

### v1.20.6

- Replace spaces with underscores in exported filenames — photos with spaces in their camera-roll name (e.g. "Photo 2026-03-15.jpg") are saved as "Photo_2026-03-15.jpg" so filenames are URL-safe in the blog

---

### v1.20.5

- Export button in curation action bar — "Export" button alongside the keyboard shortcut so selection can be exported without memorising the hotkey; curation view stays open after export so you can select different photos and create another post without re-opening the date picker

---

### v1.20.4

- Adjustable thumbnail size in curation grid — small↔large photo icon slider in the action bar scales thumbnails from 100 px to 320 px; grid reflows automatically

---

### v1.20.3

- Fix exported photos rotated 90° — curation export now bakes EXIF orientation into pixel data (via CIImage.oriented) before stripping metadata or resizing, matching the fix already present in the regular drag-and-drop export path

---

### v1.20.2

- Preserve original filename on export — exported images now keep their camera-roll name (e.g. IMG_1234.jpg) instead of being renamed to date-event-seq.jpg; only the extension changes when HEIC is converted to JPEG

---

### v1.20.1

- Fix export failing with "volume is read only" — upfront guard now catches an empty or system-volume path before attempting any writes; error alert includes an "Open Settings" button to fix the path immediately

---

### v1.20.0

- Create New Post from curation — after exporting, the "Create New Post" button opens the post editor with the exported photos pre-loaded and image refs already in the markdown body
- Fix map pin tumbling — pins are now cached in @State and only rebuilt when the cluster changes (not on every selection toggle); PhotoPin is fully static with no dynamic state, which prevents MapKit from re-presenting annotations

---

### v1.19.9

- Fix map pin tumbling repeatedly — icon name no longer swaps between camera.fill and checkmark (selection shown by fill color instead); `.transaction { animation = nil }` suppresses all animation on the pin, including MapKit re-presentation
- Split panel: sub-event legend now shows a colored rectangle chip with photo count per group (e.g. "32 photos") so it's clear which colored strip on the thumbnails maps to which sub-event

---

### v1.19.8

- Split Event — "Split Event" button in the curation action bar opens a panel with Time / Location / Both mode selector and live sliders; photos are color-coded by sub-event in real time as thresholds are adjusted; "Apply Split" breaks the cluster into separately-named events

---

### v1.19.7

- Fix map view camera icon tumbling repeatedly — removed withAnimation from region update; MapKit animates region changes itself, and the implicit animation was bleeding into MapAnnotation content and spinning the icon
- Event sidebar now shows total photo count ("278 photos") as primary info; selected count appears in accent colour only when photos are selected

---

### v1.19.6

- Map view in photo curation — grid/map toggle in the event action bar; photos with GPS appear as pins on a MapKit map; tapping a pin opens the full-size detail sheet; map auto-fits to the event bounding box; photos without GPS show a count badge

---

### v1.19.5

- Fix photo timestamps showing in device timezone (KST) instead of where the photo was taken — reverse-geocoding now also captures CLPlacemark.timeZone and uses it to format timestamps in the grid and detail sheet; photos without GPS continue to show device-local time

---

### v1.19.4

- Fix curation grid: photos no longer appear dimmed — removed 50% opacity on unselected thumbnails; selection is indicated by the accent border and checkmark alone

---

### v1.19.3

- Double-click a photo to open it full-size — sheet shows the photo at up to 2400 px with ←/→ keyboard navigation and S to toggle export selection
- Favorite toggle in the detail sheet — heart button marks/unmarks the photo in Photos.app via PHPhotoLibrary; F key shortcut; heart badge overlaid on thumbnail for already-favourited photos

---

### v1.19.2

- Screenshots now split into separate events from regular photos — clustering partitions by media type before grouping by time + location
- Screenshot events are clustered by time only (no GPS) and labelled "Screenshots" in the event list
- Each photo thumbnail now shows its timestamp and reverse-geocoded location (city, region) below the image; screenshots show a "Screenshot" label instead

---

### v1.19.1

- Fix photo curation returning no results — CI now ad-hoc signs the app binary with the Photos entitlement embedded; photolibraryd checks the code signature (not just TCC) before serving assets, so an unsigned binary always got 0 results

---

### v1.19.0

- Fix photo curation returning no results — call PHPhotoLibrary.requestAuthorization inside the GCD fetch block to open the XPC session with photolibraryd before fetching; authorizationStatus alone does not establish the connection so fetchAssets silently returned 0
- Curation empty state now shows Photos library path for easier debugging

---

### v1.18.9

- Fix photo curation returning no results — PHAsset.fetchAssets now runs on an explicit DispatchQueue.global GCD thread; Swift cooperative thread pool (Task.detached) and @MainActor both silently return 0 because photolibraryd's XPC channel requires a real GCD-backed thread

---

### v1.18.8

- Fix photo curation returning no results — PHAsset.fetchAssets now runs via Task.detached (off the Swift actor), matching the GCD context PhotoKit's XPC daemon requires; @MainActor context silently broke the photolibraryd connection

---

### v1.18.7

- Fix photo curation returning no results — move all PHAsset fetching onto the MainActor directly instead of via background thread + MainActor.run, which was silently returning empty results

---

### v1.18.6

- Curation empty state: diagnostic text is now selectable; explains when Photos library is empty on this Mac

---

### v1.18.5

- Curation empty state now shows total library photo count alongside date-range count to distinguish "wrong date range" from "Photos not accessible"

---

### v1.18.4

- Photo curation empty state shows authorization status and raw asset count so the cause of "no photos found" is visible without Console.app

---

### v1.18.3

- Fix photo curation date range: dates are now normalised to start/end of day so photos early on the first day are not missed; default range widened to 30 days; empty state shows exactly which dates were searched and offers "Try Different Dates"

---

### v1.18.2

- Fix photo curation returning no results — PHAsset.fetchAssets now runs on the main thread; removed includeAssetSourceTypes filter that silently excluded photos on macOS

---

### v1.18.1

- Batch progress updates during photo ingestion — reduces main-thread hops from per-photo to per-10, keeping large date ranges (e.g. a full month) responsive

---

### v1.18.0

- Photo Curation Workspace — pick a date range from your Photos library; photos are auto-grouped into timed events using spatio-temporal clustering; keyboard-driven grid UI to select/deselect shots; export selected photos with markdown snippet for the blog

---

### v1.17.0

- Photo strip in editor — horizontal thumbnail row above the markdown editor; hover to reveal × remove button or right-click for context menu
- Add photos while editing — drag onto the editor window or click `+` to open file picker; new refs appended without overwriting existing edits
- Remove photos while editing — deferred staging-file deletion preserves `Cmd+Z` undo of the ref line
- Orphaned thumbnail indicator — thumbnails greyed out when their ref is manually deleted from the markdown body

---

### v1.16.11

- Fix "Quit & Install" in menu-bar update popup — sheet modal state blocked `NSApp.terminate`; now dismisses the sheet before initiating the update

---

### v1.16.10

- Fix "New Post" link not opening the editor — `PendingPost.isEmpty` ignored `slug`, so setting it on "New Post" click had no effect

---

### v1.16.9

- Edit view: show "Cancel" instead of "Discard Changes" when reopening an existing post with no edits; "Discard Changes" (with confirmation) only appears once the title or body has been modified

---

### v1.16.8

- Fix images with trailing whitespace (markdown line-break `  `) not rendering in edit view — imageRefRegex `$` anchor rejected lines ending with spaces

---

### v1.16.7

- Fix static-images subpath template ignored on drag-drop: DropTargetView was reading stale flat UserDefaults keys that are never written; now decodes the active BlogProfile from `blogProfiles` JSON so the configured subpath (e.g. YYYY/MM) is applied correctly

---

### v1.16.6

- External-editor reload: add 150 ms debounce inside FileWatcher to coalesce rapid flush events from direct-write editors, preventing partial-content flicker

---

### v1.16.5

- Fix external-editor live reload: also watch .rename/.delete events so atomic-save editors (VSCode, Neovim, etc.) trigger a reload; re-opens the file after each event to track the new inode

---

### v1.16.4

- Fix OTA "Quit & Install": write update script to /tmp, run via nohup for true process detachment, strip quarantine xattr so macOS doesn't block the relaunched app

---

### v1.16.3

- Live reload from external editor — editor body refreshes automatically when the markdown file is modified outside Folio (e.g. in VSCode or Neovim)

---

### v1.16.2

- Fix OTA install: "Quit & Install" now correctly replaces the app bundle — previously `cp -Rf` nested the new app inside the old one (because the destination directory already existed) so the update was silently discarded and the old version relaunched

---

### v1.16.1

- Image resize cap now defaults to 1024 px (long edge) and is enabled for all new profiles — previously the cap was off by default

---

### v1.16.0

- Video support: drag-and-drop `.mp4`, `.mov`, and `.webm` files from Finder; inserts a Hugo `{{< video >}}` shortcode at the cursor position and copies the file to the static directory on save; preview panel shows a film-strip placeholder (closes #29)

---

### v1.15.4

- Fix: OTA auto-update now works — removed App Sandbox from the main app so the install script can replace Folio.app in place (sandbox blocked the cp command silently, causing the old app to relaunch)

---

### v1.15.3

- Settings: renamed "General" tab to "Blog"

---

### v1.15.2

- OTA update: after downloading, Folio extracts the zip automatically and shows a "Quit & Install" button; the app quits, replaces itself in-place, and relaunches without any manual steps

---

### v1.15.1

- Fix: re-editing an existing post then discarding no longer deletes the post files — "Reset" is now "Discard Changes" when re-editing and only closes the editor without touching files
- Fix: opening an existing post from Browse Posts no longer inherits the previous session's cancel record, preventing accidental deletion via "Cancel last post"

---

### v1.15.0

- Keyboard shortcuts: `⌘N` New Post, `⌘B` Browse Posts, `⌘S` Save (replaces `⌘⇧↩`), `⌘⇧U` Publish (closes #35)
- Check for Updates: new Folio menu bar item; shows a popup with current status and a Download button when an update is available (closes #35)

---

### v1.14.0

- Editor performance: preview panel now debounces updates (300 ms after last keystroke) so typing stays fast with long posts (closes #34)

---

### v1.13.0

- Taxonomy manager: view all categories, tags, and series with post counts; rename or merge terms across every post from Settings → General (closes #21)

---

### v1.12.1

- Fix: post list rows are now single-line and compact (date, title, category chips on one row)
- Fix: split-view divider now correctly resizes editor and preview panels

---

### v1.12.0

- Post list view: browse all existing posts in the content directory, sorted by date; tap any row to open it for re-editing (closes #15)

---

### v1.11.0

- Settings → Git: per-profile toggle to auto git commit & push on Save, with a customisable commit message template (`{{title}}` token) — works with any remote (closes #22)

---

### v1.10.2

- Settings → Image Export: "Fix Orientation" button corrects rotation on already-exported images in staticImagesPath in-place

---

### v1.10.1

- Fix: exported images now respect EXIF orientation — photos taken in portrait or upside-down are correctly rotated when stripped or resized

---

### v1.10.0

- Preview button: launch `hugo server` and open the current post in the browser before publishing — hugo path configurable per profile in Settings (closes #18)

---

### v1.9.0

- Settings: auto-read Hugo config (hugo.toml/yaml/json, config.toml/yaml/json) when Blog Root is set — pre-fills Content Path and Images Path from contentDir/staticDir (closes #24)

---

### v1.8.9

- Fix: What's New popup no longer appears empty — skipped silently when no release notes exist for intermediate versions

---

### v1.8.8

- Settings: Tags section shows count instead of chip list — categories and series still editable as chips

---

### v1.8.7

- Fix: BlogProfile decode now uses custom init(from:) with decodeIfPresent — property-level defaults are ignored by Swift's synthesized Codable decoder, causing keyNotFound for missing fields in old data

---

### v1.8.6

- Debug: NSLog blogProfiles load result on startup (NSLog appears in Console.app unlike print)

---

### v1.8.5

- Debug: log blogProfiles load result on startup to diagnose migration issues

---

### v1.8.4

- Fix: Blogger → Folio migration now works — several fields missing from old data (autoScanEnabled, customFrontmatterFields, stripEXIF, knownTags) caused JSON decode to fail silently; all fields now have property-level defaults

---

### v1.8.3

- Fix: Blogger → Folio migration failed silently — knownTags missing from old data caused JSON decode to fail, skipping profile migration entirely

---

### v1.8.2



---

### v1.8.1

- Scan Posts now collects tags from existing posts — tag suggestions appear in the post editor menu; Tags section added to Settings (closes #13)
- Fix: Series (and Categories) section stays empty after Scan Posts — draft was not refreshed from updated profile after scan completed
- Fix: Blog settings lost after updating from Blogger to Folio — profiles are now auto-migrated from the old app group on first launch

---

### v1.8

- What's New sheet on first launch of each new version — shows changes since the last-seen version (closes #32)

---

### v1.7

- Rename app from Blogger to Folio — new bundle ID `com.folio.app`, app group `group.com.folio.app`, URL scheme `folio://`
- GitHub Pages release notes site at https://cychong47.github.io/folio/ — auto-generated from HISTORY.md on every CI push
- Settings → Updates now shows a "Release Notes" link

---

### v1.6

- Strip GPS & device EXIF metadata on image export (closes #30) — new Privacy toggle in Settings → Image Export (on by default)

---

### v1.5

- Cap exported image dimensions per profile (closes #28) — max long-edge setting in Settings → Image Export; images downscaled while preserving aspect ratio

---

### v1.4

- Custom frontmatter fields per blog profile (closes #23) — define extra key/value pairs in Settings → Custom Frontmatter; appended to every post's frontmatter at Save time

---

### v1.3

- Text + image preview panel (closes #14) — right panel now shows typed text and images in document order so you can see how captions relate to photos

---

### v1.2

- Auto-scan for categories and series (closes #13) — background scan every 30 minutes; manual "Scan Posts" button still available; scan timing shown after each run

---

### v1.1

- OTA update flow: CI now publishes a GitHub Release on every push so the in-app updater finds it (closes #12)
- Delete local post files automatically after GitHub publish (closes #11)
- Empty default title with red-border validation — Save is blocked until title is filled (closes #10)
- Sort drag-and-drop photos by filename ascending, preserving capture order (closes #9)
- Non-EXIF image dates (screenshots) resolved via PHAsset.creationDate when Photos access is granted

---

### v1.0

- Split-view post editor: monospaced markdown editor on the left, photo gallery on the right
- Drag & drop photos from Photos.app (NSFilePromiseReceiver) and Finder
- Hugo frontmatter auto-generation: title, date (with time + timezone), categories, tags, series
- Live slug auto-generated from title; editable independently
- Filename format: `YYYY-MM-DD-slug.md` derived from EXIF DateTimeOriginal
- GitHub publish via REST API — no git binary required; supports GitHub, Codeberg, Gitea
- Multi-blog profiles: each profile stores paths, subpath templates, categories, GitHub settings
- Settings export / import as JSON for moving to another Mac
- OTA updates: Settings → Updates checks GitHub releases, downloads and opens zip
- Share Extension from Photos.app
- Categories management: Scan Posts collects from existing markdown files; chip-based editor
- Subpath templates: YYYY, MM, DD tokens for content and images directories
- Theme switcher: System / Light / Dark with warm-cream / dark-charcoal palette
- Duplicate photo prevention, import progress overlay, image permissions (0644)
- Quit on window close
