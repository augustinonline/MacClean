import Foundation

@MainActor
final class CleanerViewModel: ObservableObject {
    @Published var result = ScanResult()
    @Published var selectedPaths: Set<String> = []
    @Published var quickWins: [QuickWin] = []

    @Published var isScanning = false
    @Published var statusMessage = "Ready"
    @Published var largeFileThresholdMB: Double = 200

    @Published var cleanupPulse = 0
    @Published var lastCleanupCount = 0

    private let engine = CleanerEngine()

    func runScan() {
        isScanning = true
        statusMessage = "Analyzing temp, cache, duplicates, and smart categories..."

        Task {
            let scanResult = await engine.scan()
            self.result = scanResult
            self.quickWins = buildQuickWins(from: scanResult)
            self.selectedPaths = defaultSelection(from: scanResult)
            self.statusMessage = "Scan complete"
            self.isScanning = false
        }
    }

    func applyQuickWin(_ win: QuickWin) {
        selectedPaths.formUnion(win.candidatePaths)
        statusMessage = "Quick Win applied: \(win.title)"
    }

    func clearSelection() {
        selectedPaths.removeAll()
        statusMessage = "Selection cleared"
    }

    func toggleSelection(path: String) {
        if selectedPaths.contains(path) {
            selectedPaths.remove(path)
        } else {
            selectedPaths.insert(path)
        }
    }

    func selectSmartCategory(_ category: SmartCleanCategory) {
        selectedPaths.formUnion(files(for: category).map(\.path))
        statusMessage = "Selected \(category.rawValue)"
    }

    func selectDuplicateGroup(_ group: DuplicateGroup) {
        selectedPaths.formUnion(group.duplicatesOnly.map(\.path))
        statusMessage = "Selected duplicate copies"
    }

    func removeSelected() {
        remove(paths: selectedPaths)
    }

    func remove(paths: Set<String>) {
        let lookup = fileLookupByPath()
        let items = paths.compactMap { lookup[$0] }
        guard items.isEmpty == false else {
            statusMessage = "No files selected"
            return
        }

        let count = engine.delete(items)
        lastCleanupCount = count
        if count > 0 {
            cleanupPulse += 1
        }
        statusMessage = "Moved \(count) files to Trash"

        let removedPaths = Set(items.map(\.path))
        result.tempFiles.removeAll { removedPaths.contains($0.path) }
        result.cacheFiles.removeAll { removedPaths.contains($0.path) }
        result.largeFiles.removeAll { removedPaths.contains($0.path) }
        result.developerFiles.removeAll { removedPaths.contains($0.path) }
        result.archaeologyFiles.removeAll { removedPaths.contains($0.path) }
        result.oldScreenshots.removeAll { removedPaths.contains($0.path) }
        result.staleDownloads.removeAll { removedPaths.contains($0.path) }
        result.desktopClutter.removeAll { removedPaths.contains($0.path) }
        result.duplicateGroups = result.duplicateGroups
            .map { DuplicateGroup(hash: $0.hash, items: $0.items.filter { removedPaths.contains($0.path) == false }) }
            .filter { $0.items.count > 1 }

        selectedPaths.removeAll()
        quickWins = buildQuickWins(from: result)
    }

    var selectedFileItems: [FileItem] {
        let lookup = fileLookupByPath()
        return selectedPaths.compactMap { lookup[$0] }.sorted(by: { $0.size > $1.size })
    }

    var selectedBytes: Int64 {
        let lookup = fileLookupByPath()
        return selectedPaths.reduce(0) { $0 + (lookup[$1]?.size ?? 0) }
    }

    var animatedSavingsText: String {
        result.totalSavingsCandidate.prettySize
    }

    var filteredLargeFiles: [FileItem] {
        let threshold = Int64(largeFileThresholdMB * 1024 * 1024)
        return result.largeFiles.filter { $0.size >= threshold }
    }

    var duplicateSavings: Int64 {
        result.duplicateGroups.reduce(0) { $0 + $1.potentialSavings }
    }

    var smartBuckets: [SmartBucket] {
        SmartCleanCategory.allCases.map {
            SmartBucket(category: $0, files: files(for: $0))
        }
    }

    var dashboardStats: [(String, String, String)] {
        [
            ("Potential Recovery", result.totalSavingsCandidate.prettySize, "sparkles"),
            ("Duplicate Savings", duplicateSavings.prettySize, "square.on.square"),
            ("Large Files", "\(filteredLargeFiles.count)", "externaldrive"),
            ("Developer Waste", result.developerFiles.reduce(0) { $0 + $1.size }.prettySize, "hammer")
        ]
    }

    private func files(for category: SmartCleanCategory) -> [FileItem] {
        switch category {
        case .oldScreenshots: return result.oldScreenshots
        case .staleDownloads: return result.staleDownloads
        case .desktopClutter: return result.desktopClutter
        case .archaeology: return result.archaeologyFiles
        }
    }

    private func buildQuickWins(from result: ScanResult) -> [QuickWin] {
        let tempAndCache = (result.tempFiles.prefix(220) + result.cacheFiles.prefix(320))
        let duplicatePaths = result.duplicateGroups.prefix(28).flatMap { $0.duplicatesOnly }.map(\.path)
        let developerPaths = Array(result.developerFiles.prefix(220).map(\.path))
        let archaeologyPaths = Array(result.archaeologyFiles.prefix(260).map(\.path))

        let wins = [
            buildQuickWin(
                title: "Quick Flush",
                detail: "AI suggests a temp + cache sweep with low risk",
                files: Array(tempAndCache)
            ),
            buildQuickWin(
                title: "Duplicate Collapse",
                detail: "AI grouped exact duplicates and keeps freshest copies",
                explicitPaths: duplicatePaths,
                sourceFiles: result.duplicateGroups.flatMap { $0.duplicatesOnly }
            ),
            buildQuickWin(
                title: "Dev Artifact Sweep",
                detail: "Targets node_modules, build outputs, and Xcode DerivedData",
                explicitPaths: developerPaths,
                sourceFiles: Array(result.developerFiles.prefix(220))
            ),
            buildQuickWin(
                title: "Time Capsule Recovery",
                detail: "Files untouched for months with strong reclaim potential",
                explicitPaths: archaeologyPaths,
                sourceFiles: Array(result.archaeologyFiles.prefix(260))
            )
        ]

        return wins.filter { $0.candidatePaths.isEmpty == false }
    }

    private func buildQuickWin(title: String, detail: String, files: [FileItem]) -> QuickWin {
        let space = files.reduce(0) { $0 + $1.size }
        let seconds = max(8, files.count / 12)
        let score = aiScore(forBytes: space, fileCount: files.count)
        return QuickWin(
            title: title,
            detail: detail,
            estimatedSpace: space,
            estimatedSeconds: seconds,
            aiScore: score,
            candidatePaths: files.map(\.path)
        )
    }

    private func buildQuickWin(title: String, detail: String, explicitPaths: [String], sourceFiles: [FileItem]) -> QuickWin {
        let cappedSource = sourceFiles.prefix(300)
        let space = cappedSource.reduce(0) { $0 + $1.size }
        let seconds = max(10, explicitPaths.count / 11)
        let score = aiScore(forBytes: space, fileCount: explicitPaths.count)
        return QuickWin(
            title: title,
            detail: detail,
            estimatedSpace: space,
            estimatedSeconds: seconds,
            aiScore: score,
            candidatePaths: Array(explicitPaths.prefix(300))
        )
    }

    private func aiScore(forBytes bytes: Int64, fileCount: Int) -> Int {
        let byteScore = min(70, Int(Double(bytes) / 1_000_000_000 * 20))
        let fileScore = min(30, fileCount / 8)
        return max(50, min(99, 50 + byteScore + fileScore))
    }

    private func defaultSelection(from result: ScanResult) -> Set<String> {
        var selection = Set<String>()
        selection.formUnion(result.tempFiles.prefix(60).map(\.path))
        selection.formUnion(result.cacheFiles.prefix(100).map(\.path))
        selection.formUnion(result.duplicateGroups.prefix(20).flatMap { $0.duplicatesOnly.map(\.path) })
        return selection
    }

    private func fileLookupByPath() -> [String: FileItem] {
        var lookup: [String: FileItem] = [:]

        for item in result.allFiles {
            lookup[item.path] = item
        }

        for group in result.duplicateGroups {
            for item in group.items {
                lookup[item.path] = item
            }
        }

        return lookup
    }
}
