import Foundation
import SwiftUI
import AppKit
import ImageIO
import CoreImage
import Photos

@MainActor
class CurationStore: ObservableObject {
    @Published var clusters: [EventCluster] = []
    @Published var selectedClusterIndex: Int = 0
    @Published var focusedAssetIndex: Int = 0
    @Published var isIngesting: Bool = false
    @Published var ingestProgress: (Int, Int) = (0, 0)
    @Published var isRenaming: Bool = false
    @Published var pendingRename: String = ""
    @Published var exportedMarkdown: String? = nil
    @Published var exportedPostDate: Date? = nil
    @Published var isExporting: Bool = false
    @Published var exportError: String? = nil
    @Published var exportStatus: String? = nil
    @Published var dateRange: (start: Date, end: Date)? = nil
    @Published var noLocationTimeZone: TimeZone? = nil
    @Published var lastFetchCount: Int = 0    // date-range count
    @Published var lastLibraryTotal: Int = 0  // total library count (no filter)
    @Published var lastAuthStatus: String = ""
    @Published var curationDiagnostics: [String] = []
    private var locationTimeZoneCache: [String: TimeZone] = [:]

    struct RangeMapTarget: Identifiable {
        var id: UUID { asset.id }
        let asset: CurationAsset
        let clusterIndex: Int
        let visibleAssetIndex: Int
    }

    private struct MetadataLoadResult {
        var data: Data?
        var source: String
        var resourceSummary: String
    }

    nonisolated static func photoLibraryMetadataRequestOptions() -> PHImageRequestOptions {
        let options = PHImageRequestOptions()
        options.version = .original
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        return options
    }

    nonisolated static func photoLibraryMetadataResourceRequestOptions() -> PHAssetResourceRequestOptions {
        let options = PHAssetResourceRequestOptions()
        options.isNetworkAccessAllowed = true
        return options
    }

    var dateRangeLabel: String {
        guard let r = dateRange else { return "" }
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        if Calendar.current.isDate(r.start, inSameDayAs: r.end) {
            return f.string(from: r.start)
        }
        return "\(f.string(from: r.start)) – \(f.string(from: r.end))"
    }

    var activeCluster: EventCluster? {
        guard clusters.indices.contains(selectedClusterIndex) else { return nil }
        return clusters[selectedClusterIndex]
    }

    var selectedClusters: [EventCluster] {
        clusters.filter { $0.selectedCount > 0 }.sorted { $0.displaySortDate < $1.displaySortDate }
    }

    var totalSelectedCount: Int {
        clusters.reduce(0) { $0 + $1.selectedCount }
    }

    var visibleAssets: [CurationAsset] {
        guard let cluster = activeCluster else { return [] }
        // Show only stack primaries (or unstacked photos), plus all stacked when expanded
        // For simplicity in Phase 1, show all assets
        return cluster.assets.sorted { $0.displaySortDate < $1.displaySortDate }
    }

    func rangeMapTargets() -> [RangeMapTarget] {
        clusters.enumerated()
            .flatMap { clusterIndex, cluster -> [RangeMapTarget] in
                cluster.assets.sorted { $0.displaySortDate < $1.displaySortDate }
                    .enumerated()
                    .compactMap { visibleAssetIndex, asset in
                        guard asset.coordinate != nil else { return nil }
                        return RangeMapTarget(
                            asset: asset,
                            clusterIndex: clusterIndex,
                            visibleAssetIndex: visibleAssetIndex
                        )
                    }
            }
            .sorted { lhs, rhs in
                if lhs.asset.displaySortDate == rhs.asset.displaySortDate {
                    return lhs.asset.id.uuidString < rhs.asset.id.uuidString
                }
                return lhs.asset.displaySortDate < rhs.asset.displaySortDate
            }
    }

    func rangeMapHiddenAssetCount() -> Int {
        clusters.reduce(0) { count, cluster in
            count + cluster.assets.filter { $0.coordinate == nil }.count
        }
    }

    @discardableResult
    func selectRangeMapTarget(assetID: UUID) -> Int? {
        guard let target = rangeMapTargets().first(where: { $0.asset.id == assetID }) else {
            return nil
        }
        selectedClusterIndex = target.clusterIndex
        setFocusedAssetIndex(target.visibleAssetIndex)
        return target.visibleAssetIndex
    }

    func ingest(startDate: Date, endDate: Date, noLocationTimeZone: TimeZone? = nil) async {
        isIngesting = true
        ingestProgress = (0, 0)
        lastFetchCount = 0
        lastLibraryTotal = 0
        lastAuthStatus = ""
        curationDiagnostics = []
        dateRange = (start: startDate, end: endDate)
        self.noLocationTimeZone = noLocationTimeZone

        // Check auth — all PhotoKit calls stay on the MainActor (avoids thread-hop issues)
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        lastAuthStatus = authStatusLabel(status)
        guard status == .authorized || status == .limited else {
            isIngesting = false
            return
        }

        let queryRange = PhotoDateRangeFilter.photoKitQueryRange(startDate: startDate, endDate: endDate)
        let opts = PHFetchOptions()
        opts.predicate = NSPredicate(
            format: "creationDate >= %@ AND creationDate <= %@",
            queryRange.start as CVarArg, queryRange.end as CVarArg
        )
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]

        // Run on a GCD thread. requestAuthorization is called first — it does more than
        // authorizationStatus: it opens the XPC session with photolibraryd. Skipping it
        // and using authorizationStatus alone leaves the session unopened, so fetchAssets
        // silently returns 0 even when TCC reports "Authorized".
        let (libraryTotal, result): (Int, PHFetchResult<PHAsset>) =
            await withCheckedContinuation { cont in
                DispatchQueue.global(qos: .userInitiated).async {
                    let sema = DispatchSemaphore(value: 0)
                    PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in sema.signal() }
                    sema.wait()

                    let all = PHAsset.fetchAssets(with: .image, options: nil)
                    let range = PHAsset.fetchAssets(with: .image, options: opts)
                    cont.resume(returning: (all.count, range))
                }
            }
        lastLibraryTotal = libraryTotal
        let total = result.count

        // Build CurationAsset array; yield every 10 items so the progress bar updates
        var assets: [CurationAsset] = []
        assets.reserveCapacity(total)
        for i in 0 ..< total {
            let ph = result.object(at: i)
            let metadata = await photoLibraryMetadataData(for: ph)
            let metadataData = metadata.data
            let coord = ph.location.map {
                CLLocationCoordinate2D(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
            } ?? metadataData.flatMap {
                MetadataIngestionService.gpsCoordinate(from: $0)
            }
            let initialEXIFTimestamp = metadataData.flatMap { MetadataIngestionService.exifTimestamp(from: $0) }
            let cameraModel = metadataData.flatMap { MetadataIngestionService.cameraModel(from: $0) }
            let locationTimeZone = await timeZone(for: coord)
            let appliedNoLocationTimeZone = initialEXIFTimestamp?.timeZone == nil && coord == nil
                ? noLocationTimeZone
                : nil
            let exifTimestamp = metadataData.flatMap {
                MetadataIngestionService.exifTimestamp(
                    from: $0,
                    assumedTimeZone: locationTimeZone ?? appliedNoLocationTimeZone
                )
            }
            let timestampResolution = Self.resolvedPhotoLibraryTimestamp(
                exifTimestamp: exifTimestamp,
                locationTimeZone: locationTimeZone,
                noLocationTimeZone: appliedNoLocationTimeZone,
                creationDate: ph.creationDate,
                fallbackDate: Date()
            )
            let timestamp = timestampResolution.date
            let captureTimeZone = timestampResolution.timeZone
            let isInSelectedDateRange = PhotoDateRangeFilter.contains(
                timestamp,
                captureTimeZone: captureTimeZone,
                displayTimeZone: locationTimeZone,
                startDate: startDate,
                endDate: endDate
            )
            let filterSummary = PhotoDateRangeFilter.debugSummary(
                timestamp,
                captureTimeZone: captureTimeZone,
                displayTimeZone: locationTimeZone,
                startDate: startDate,
                endDate: endDate
            )

            let diagnostic = appendDiagnostic(
                phAsset: ph,
                metadata: metadata,
                exifTimestamp: exifTimestamp,
                locationTimeZone: locationTimeZone,
                noLocationTimeZone: appliedNoLocationTimeZone,
                cameraModel: cameraModel,
                finalTimestamp: timestamp,
                filterSummary: filterSummary,
                resolution: timestampResolution.source,
                included: isInSelectedDateRange
            )

            if isInSelectedDateRange {
                assets.append(CurationAsset(
                    phAsset: ph, url: nil,
                    filename: Self.assetFilename(ph),
                    timestamp: timestamp,
                    captureTimeZone: captureTimeZone ?? locationTimeZone,
                    coordinate: coord,
                    pixelSize: CGSize(width: ph.pixelWidth, height: ph.pixelHeight),
                    isScreenshot: ph.mediaSubtypes.contains(.photoScreenshot),
                    isFavorite: ph.isFavorite,
                    curationDiagnostic: diagnostic,
                    usesPhotoLibraryCreationDate: timestampResolution.source.hasPrefix("creation:"),
                    cameraModel: cameraModel
                ))
            }
            if (i + 1) % 10 == 0 || i == total - 1 {
                ingestProgress = (i + 1, total)
                await Task.yield()
            }
        }

        lastFetchCount = assets.count
        clusters = ClusteringEngine.cluster(assets: assets)
        selectedClusterIndex = 0
        focusedAssetIndex = 0
        isIngesting = false
    }

    private func authStatusLabel(_ status: PHAuthorizationStatus) -> String {
        switch status {
        case .authorized:    return "Authorized"
        case .limited:       return "Limited"
        case .denied:        return "Denied"
        case .restricted:    return "Restricted"
        case .notDetermined: return "Not Determined"
        @unknown default:    return "Unknown (\(status.rawValue))"
        }
    }

    nonisolated static func resolvedPhotoLibraryTimestamp(
        exifTimestamp: (date: Date, timeZone: TimeZone?)?,
        locationTimeZone: TimeZone?,
        noLocationTimeZone: TimeZone?,
        creationDate: Date?,
        fallbackDate: Date
    ) -> (date: Date, timeZone: TimeZone?, source: String) {
        if let exifTimestamp, locationTimeZone != nil, let creationDate,
           abs(exifTimestamp.date.timeIntervalSince(creationDate)) > 2 * 3600 {
            return (creationDate, nil, "creation:diverged-exif")
        }
        if let exifTimestamp, let locationTimeZone, let exifTimeZone = exifTimestamp.timeZone,
           exifTimeZone.secondsFromGMT() != locationTimeZone.secondsFromGMT(),
           let creationDate,
           abs(exifTimestamp.date.timeIntervalSince(creationDate)) <= 2 * 3600 {
            return (exifTimestamp.date, locationTimeZone, "exif:gps-timezone")
        }
        if let exifTimestamp, locationTimeZone == nil, let noLocationTimeZone {
            return (exifTimestamp.date, noLocationTimeZone, "exif:manual-offset")
        }
        if let exifTimestamp, exifTimestamp.timeZone != nil || locationTimeZone != nil {
            return (exifTimestamp.date, exifTimestamp.timeZone ?? locationTimeZone, "exif")
        }
        if let exifTimestamp {
            return (exifTimestamp.date, nil, "exif:camera-local")
        }
        if let creationDate {
            return (creationDate, nil, "creation:no-exif")
        }
        return (fallbackDate, nil, "fallback")
    }

    private func appendDiagnostic(
        phAsset: PHAsset,
        metadata: MetadataLoadResult,
        exifTimestamp: (date: Date, timeZone: TimeZone?)?,
        locationTimeZone: TimeZone?,
        noLocationTimeZone: TimeZone?,
        cameraModel: String?,
        finalTimestamp: Date,
        filterSummary: String,
        resolution: String,
        included: Bool
    ) -> String {
        let line = [
            included ? "IN" : "OUT",
            "file=\(Self.assetFilename(phAsset))",
            "creation=\(Self.debugDate(phAsset.creationDate))",
            "source=\(metadata.source)",
            "resources=\(metadata.resourceSummary)",
            "exif=\(Self.debugDate(exifTimestamp?.date))",
            "exifTZ=\(Self.debugTimeZone(exifTimestamp?.timeZone))",
            "locTZ=\(Self.debugTimeZone(locationTimeZone))",
            "manualNoLocTZ=\(Self.debugTimeZone(noLocationTimeZone))",
            "camera=\(cameraModel ?? "nil")",
            "resolution=\(resolution)",
            "final=\(Self.debugDate(finalTimestamp))",
            filterSummary
        ].joined(separator: " | ")
        if curationDiagnostics.count < 80 {
            curationDiagnostics.append(line)
        }
        print("[Photolog][CurationDate] \(line)")
        return line
    }

    func toggleSelection(assetID: UUID) {
        guard clusters.indices.contains(selectedClusterIndex) else { return }
        if let i = clusters[selectedClusterIndex].assets.firstIndex(where: { $0.id == assetID }) {
            clusters[selectedClusterIndex].assets[i].isSelected.toggle()
        }
    }

    func setFocusedAssetIndex(_ index: Int) {
        guard !visibleAssets.isEmpty else {
            focusedAssetIndex = 0
            return
        }
        focusedAssetIndex = min(max(index, 0), visibleAssets.count - 1)
    }

    func toggleFocusedAssetSelection() {
        guard visibleAssets.indices.contains(focusedAssetIndex) else { return }
        toggleSelection(assetID: visibleAssets[focusedAssetIndex].id)
    }

    func selectAll() {
        guard clusters.indices.contains(selectedClusterIndex) else { return }
        for i in clusters[selectedClusterIndex].assets.indices {
            clusters[selectedClusterIndex].assets[i].isSelected = true
        }
    }

    func deselectAll() {
        for clusterIndex in clusters.indices {
            for assetIndex in clusters[clusterIndex].assets.indices {
                clusters[clusterIndex].assets[assetIndex].isSelected = false
            }
        }
    }

    func beginRename() {
        guard let cluster = activeCluster else { return }
        pendingRename = cluster.name
        isRenaming = true
    }

    func applySplit(at clusterIndex: Int, temporalThreshold: TimeInterval, spatialThreshold: Double, mode: SplitMode) {
        guard clusters.indices.contains(clusterIndex) else { return }
        let original = clusters[clusterIndex]
        let groups = ClusteringEngine.splitIntoGroups(
            assets: original.assets,
            temporalThreshold: temporalThreshold,
            spatialThreshold: spatialThreshold,
            mode: mode
        )
        guard groups.count > 1 else { return }
        let newClusters = groups.enumerated().map { (i, group) -> EventCluster in
            let dates = group.map(\.timestamp)
            return EventCluster(
                name: "\(original.name) – \(i + 1)",
                assets: group,
                startDate: dates.min() ?? Date(),
                endDate: dates.max() ?? Date()
            )
        }
        clusters.remove(at: clusterIndex)
        clusters.insert(contentsOf: newClusters, at: min(clusterIndex, clusters.count))
        clusters.sort { $0.displaySortDate < $1.displaySortDate }
        if let firstIdx = clusters.firstIndex(where: { $0.id == newClusters[0].id }) {
            selectedClusterIndex = firstIdx
        }
    }

    func commitRename() {
        let trimmed = pendingRename.trimmingCharacters(in: .whitespaces)
        guard clusters.indices.contains(selectedClusterIndex), !trimmed.isEmpty else {
            isRenaming = false; return
        }
        clusters[selectedClusterIndex].name = trimmed
        isRenaming = false
    }

    func toggleFavorite(assetID: UUID) async {
        guard let (ci, ai) = findAsset(id: assetID),
              let phAsset = clusters[ci].assets[ai].phAsset else { return }
        let newValue = !clusters[ci].assets[ai].isFavorite
        await withCheckedContinuation { cont in
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest(for: phAsset).isFavorite = newValue
            }) { _, _ in cont.resume() }
        }
        // Re-locate in case clusters mutated during the await
        if let (ci2, ai2) = findAsset(id: assetID) {
            clusters[ci2].assets[ai2].isFavorite = newValue
        }
    }

    private func findAsset(id: UUID) -> (Int, Int)? {
        for (ci, cluster) in clusters.enumerated() {
            if let ai = cluster.assets.firstIndex(where: { $0.id == id }) {
                return (ci, ai)
            }
        }
        return nil
    }

    private nonisolated func photoLibraryImageData(for asset: PHAsset) async -> Data? {
        await withCheckedContinuation { continuation in
            let options = Self.photoLibraryMetadataRequestOptions()

            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
                guard let data else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: data)
            }
        }
    }

    private nonisolated func photoLibraryMetadataData(for asset: PHAsset) async -> MetadataLoadResult {
        let resources = PHAssetResource.assetResources(for: asset)
        let resourceSummary = resources.map {
            "\(Self.resourceTypeName($0.type)):\($0.originalFilename)"
        }.joined(separator: ",")
        guard let resource = Self.preferredMetadataResource(from: resources) else {
            return MetadataLoadResult(
                data: await photoLibraryImageData(for: asset),
                source: "imageManager:no-resource",
                resourceSummary: resourceSummary.isEmpty ? "none" : resourceSummary
            )
        }

        let originalExt = (resource.originalFilename as NSString).pathExtension
        let tempExt = originalExt.isEmpty ? "photo" : originalExt
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + "." + tempExt)
        defer { try? FileManager.default.removeItem(at: tempURL) }

        do {
            try await writePHAssetResource(resource, to: tempURL)
            return MetadataLoadResult(
                data: try Data(contentsOf: tempURL),
                source: "assetResource:\(Self.resourceTypeName(resource.type)):\(resource.originalFilename)",
                resourceSummary: resourceSummary
            )
        } catch {
            return MetadataLoadResult(
                data: await photoLibraryImageData(for: asset),
                source: "imageManager:fallback:\(Self.resourceTypeName(resource.type)):\(resource.originalFilename)",
                resourceSummary: resourceSummary
            )
        }
    }

    nonisolated static func preferredMetadataResource(from resources: [PHAssetResource]) -> PHAssetResource? {
        let preferredTypes: [PHAssetResourceType] = [
            .adjustmentBasePhoto,
            .fullSizePhoto,
            .photo,
            .alternatePhoto
        ]
        for type in preferredTypes {
            if let resource = resources.first(where: { $0.type == type }) {
                return resource
            }
        }
        return resources.first
    }

    private nonisolated static func resourceTypeName(_ type: PHAssetResourceType) -> String {
        switch type {
        case .photo: return "photo"
        case .video: return "video"
        case .audio: return "audio"
        case .alternatePhoto: return "alternatePhoto"
        case .fullSizePhoto: return "fullSizePhoto"
        case .fullSizeVideo: return "fullSizeVideo"
        case .adjustmentData: return "adjustmentData"
        case .adjustmentBasePhoto: return "adjustmentBasePhoto"
        case .pairedVideo: return "pairedVideo"
        @unknown default: return "unknown(\(type.rawValue))"
        }
    }

    private nonisolated static func assetFilename(_ asset: PHAsset) -> String {
        PHAssetResource.assetResources(for: asset).first?.originalFilename ?? asset.localIdentifier
    }

    private nonisolated static func debugDate(_ date: Date?) -> String {
        guard let date else { return "nil" }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    private nonisolated static func debugTimeZone(_ timeZone: TimeZone?) -> String {
        guard let timeZone else { return "nil" }
        return "\(timeZone.identifier)(\(timeZone.secondsFromGMT()))"
    }

    private func timeZone(for coordinate: CLLocationCoordinate2D?) async -> TimeZone? {
        guard let coordinate else { return nil }
        let key = String(format: "%.2f,%.2f", coordinate.latitude, coordinate.longitude)
        if let cached = locationTimeZoneCache[key] { return cached }

        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first,
              let timeZone = placemark.timeZone else {
            return nil
        }
        locationTimeZoneCache[key] = timeZone
        return timeZone
    }

    func export(settings: AppSettings) async {
        guard let profile = settings.activeProfile else {
            exportError = "No blog profile is configured. Open Settings and add a blog profile before creating a post."
            return
        }
        await export(profile: profile)
    }

    func export(profile: BlogProfile) async {
        let selected = selectedClusters
        guard let first = selected.first else { return }
        isExporting = true
        exportError = nil
        exportStatus = nil
        exportedMarkdown = nil
        exportedPostDate = nil

        do {
            var sections: [String] = []
            for cluster in selected {
                let result = try await exportSelectedAssets(from: cluster, to: profile, includeMarkdown: true)
                if let markdown = result.markdown { sections.append(markdown) }
            }
            exportedPostDate = first.postCreationDate()
            exportedMarkdown = sections.joined(separator: "\n\n")
        } catch {
            exportError = error.localizedDescription
        }
        isExporting = false
    }

    func exportPhotos(profile: BlogProfile) async {
        guard let cluster = activeCluster else { return }
        isExporting = true
        exportError = nil
        exportStatus = nil
        exportedMarkdown = nil

        do {
            let result = try await exportSelectedAssets(from: cluster, to: profile, includeMarkdown: false)
            exportStatus = "Exported \(result.count) photo\(result.count == 1 ? "" : "s") to \(profile.name)."
        } catch {
            exportError = error.localizedDescription
        }
        isExporting = false
    }

    private struct ExportedCurationAssets {
        let markdown: String?
        let count: Int
    }

    private enum CurationExportFailure: LocalizedError {
        case noSelection(String)
        case noStaticImagesPath
        case invalidStaticImagesPath(String)

        var errorDescription: String? {
            switch self {
            case .noSelection(let clusterName):
                return "No photos selected in \"\(clusterName)\"."
            case .noStaticImagesPath:
                return "No Static Images Path is configured. Open Settings → Blog and set the path to your Hugo static/images directory."
            case .invalidStaticImagesPath(let path):
                return "Static Images Path \"\(path)\" looks like a system path. It should point to a folder inside /Users/… — please check Settings → Blog."
            }
        }
    }

    private func exportSelectedAssets(
        from cluster: EventCluster,
        to profile: BlogProfile,
        includeMarkdown: Bool
    ) async throws -> ExportedCurationAssets {
        let selected = cluster.assets.filter(\.isSelected)
        guard !selected.isEmpty else {
            throw CurationExportFailure.noSelection(cluster.name)
        }

        let rawPath = profile.staticImagesPath
        guard !rawPath.isEmpty else {
            throw CurationExportFailure.noStaticImagesPath
        }
        // Reject paths that are clearly on the read-only system volume
        // (e.g. "/images" instead of "/Users/…/blog/static/images").
        let resolvedPath = (rawPath as NSString).expandingTildeInPath
        guard resolvedPath.hasPrefix("/Users") || resolvedPath.hasPrefix("/Volumes") ||
              resolvedPath.hasPrefix("/tmp") || resolvedPath.hasPrefix("/private/tmp") else {
            throw CurationExportFailure.invalidStaticImagesPath(rawPath)
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = cluster.displayTimeZone ?? .current
        let dateStr = formatter.string(from: cluster.startDate)

        var lines: [String] = includeMarkdown ? ["## \(cluster.name) — \(dateStr)", ""] : []

        let base = URL(fileURLWithPath: resolvedPath)
        let maxDim = profile.maxImageDimension
        let stripExif = profile.stripEXIF

        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)

        var exportedCount = 0
        for asset in selected {
            let exportDirectory = Self.curationExportDirectory(
                base: base,
                captureDate: asset.timestamp,
                profile: profile
            )
            try FileManager.default.createDirectory(at: exportDirectory, withIntermediateDirectories: true)
            if let filename = try await exportAsset(asset, to: exportDirectory, maxDim: maxDim, stripExif: stripExif) {
                exportedCount += 1
                if includeMarkdown {
                    let imagePath = Self.curationMarkdownImagePath(
                        filename: filename,
                        captureDate: asset.timestamp,
                        profile: profile
                    )
                    lines.append("![](\(imagePath))")
                }
            }
        }

        return ExportedCurationAssets(
            markdown: includeMarkdown ? lines.joined(separator: "\n") : nil,
            count: exportedCount
        )
    }

    nonisolated static func curationMarkdownImagePath(
        filename: String,
        captureDate: Date,
        profile: BlogProfile
    ) -> String {
        let resolvedPrefix = AppSettings.resolveSubpath(profile.imageURLPrefix, for: captureDate)
        let slash = resolvedPrefix.hasSuffix("/") ? resolvedPrefix : resolvedPrefix + "/"
        let subpath = AppSettings.resolveSubpath(profile.staticImagesSubpath, for: captureDate)
        if subpath.isEmpty { return "\(slash)\(filename)" }
        let subpathSlash = subpath.hasSuffix("/") ? subpath : subpath + "/"
        return "\(slash)\(subpathSlash)\(filename)"
    }

    nonisolated static func curationExportDirectory(
        base: URL,
        captureDate: Date,
        profile: BlogProfile
    ) -> URL {
        let subpath = AppSettings.resolveSubpath(profile.staticImagesSubpath, for: captureDate)
        if subpath.isEmpty { return base }
        return base.appendingPathComponent(subpath, isDirectory: true)
    }

    private func exportAsset(
        _ asset: CurationAsset,
        to base: URL,
        maxDim: Int?,
        stripExif: Bool
    ) async throws -> String? {
        if let phAsset = asset.phAsset {
            // PhotoKit path: write original to temp file, then process.
            let resources = PHAssetResource.assetResources(for: phAsset)
            guard let resource = resources.first(where: { $0.type == .photo }) ?? resources.first else {
                return nil
            }
            let originalFilename = resource.originalFilename
            let originalExt = (originalFilename as NSString).pathExtension.lowercased()
            let ext = originalExt == "heic" ? "jpg" : (originalExt.isEmpty ? "jpg" : originalExt)
            let baseName = (originalFilename as NSString).deletingPathExtension
                .replacingOccurrences(of: " ", with: "_")
            let filename = "\(baseName).\(ext)"
            let destURL = base.appendingPathComponent(filename)
            let tempExt = originalExt.isEmpty ? ext : originalExt
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString + "." + tempExt)

            try await writePHAssetResource(resource, to: tempURL)
            defer { try? FileManager.default.removeItem(at: tempURL) }

            try processImage(from: tempURL, to: destURL, maxDim: maxDim, stripExif: stripExif)
            return filename
        }

        if let url = asset.url {
            let originalExt = url.pathExtension.lowercased()
            let ext = originalExt == "heic" ? "jpg" : (originalExt.isEmpty ? "jpg" : originalExt)
            let baseName = url.deletingPathExtension().lastPathComponent
                .replacingOccurrences(of: " ", with: "_")
            let filename = "\(baseName).\(ext)"
            let destURL = base.appendingPathComponent(filename)

            try processImage(from: url, to: destURL, maxDim: maxDim, stripExif: stripExif)
            return filename
        }

        return nil
    }

    private func processImage(from sourceURL: URL, to destURL: URL, maxDim: Int?, stripExif: Bool) throws {
        if let maxDim, let resized = resized(url: sourceURL, maxLongEdge: maxDim) {
            let final = stripExif ? stripped(data: resized, url: sourceURL) ?? resized : resized
            try final.write(to: destURL)
        } else if stripExif, let strippedData = stripped(url: sourceURL) {
            try strippedData.write(to: destURL)
        } else {
            if FileManager.default.fileExists(atPath: destURL.path) {
                try FileManager.default.removeItem(at: destURL)
            }
            try FileManager.default.copyItem(at: sourceURL, to: destURL)
        }
    }

    // MARK: - Private helpers

    private nonisolated func writePHAssetResource(_ resource: PHAssetResource, to url: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let options = Self.photoLibraryMetadataResourceRequestOptions()
            PHAssetResourceManager.default().writeData(for: resource, toFile: url, options: options) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    private func stripped(data: Data, url: URL) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return reEncode(source: source, url: url)
    }

    private func stripped(url: URL) -> Data? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return reEncode(source: source, url: url)
    }

    /// Bakes EXIF orientation into pixel data using CIImage so the tag can be
    /// safely dropped when re-encoding. Mirrors PhotoExporter.orientationCorrected.
    private func orientationCorrected(_ cgImage: CGImage, from source: CGImageSource) -> CGImage {
        guard let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let raw = props[kCGImagePropertyOrientation as String] as? UInt32,
              let orientation = CGImagePropertyOrientation(rawValue: raw),
              orientation != .up else { return cgImage }
        let ci = CIImage(cgImage: cgImage).oriented(orientation)
        let ctx = CIContext(options: [.useSoftwareRenderer: false])
        return ctx.createCGImage(ci, from: ci.extent) ?? cgImage
    }

    private func reEncode(source: CGImageSource, url: URL) -> Data? {
        guard let raw = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let cgImage = orientationCorrected(raw, from: source)
        let uti: CFString = (url.pathExtension.lowercased() == "png" ? "public.png" : "public.jpeg") as CFString
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, uti, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, cgImage, [
            kCGImageDestinationLossyCompressionQuality: 0.92,
            kCGImageMetadataShouldExcludeGPS: true
        ] as CFDictionary)
        CGImageDestinationFinalize(dest)
        return out as Data
    }

    private func resized(url: URL, maxLongEdge: Int) -> Data? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let raw = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        // Bake orientation before measuring — a 90°-rotated source has swapped w/h
        let cgImage = orientationCorrected(raw, from: source)
        let w = cgImage.width, h = cgImage.height
        guard max(w, h) > maxLongEdge else { return nil }
        let scale = CGFloat(maxLongEdge) / CGFloat(max(w, h))
        let nw = Int((CGFloat(w) * scale).rounded())
        let nh = Int((CGFloat(h) * scale).rounded())
        guard let ctx = CGContext(data: nil, width: nw, height: nh, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: nw, height: nh))
        guard let out = ctx.makeImage() else { return nil }
        let data = NSMutableData()
        let uti: CFString = (url.pathExtension.lowercased() == "png" ? "public.png" : "public.jpeg") as CFString
        guard let dest = CGImageDestinationCreateWithData(data, uti, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, out, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        CGImageDestinationFinalize(dest)
        return data as Data
    }
}
