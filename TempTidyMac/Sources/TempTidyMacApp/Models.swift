import Foundation

enum AppTab: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case duplicates = "Duplicates"
    case largeFiles = "Large Files"
    case smartClean = "Smart Clean"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .dashboard: return "square.grid.2x2"
        case .duplicates: return "square.on.square"
        case .largeFiles: return "externaldrive"
        case .smartClean: return "sparkles"
        }
    }
}

enum ScanCategory: String, CaseIterable, Identifiable {
    case temp = "Temp"
    case cache = "Cache"
    case duplicates = "Duplicate"
    case large = "Large"
    case developer = "Developer"
    case archaeology = "Archaeology"
    case oldScreenshots = "Old Screenshots"
    case staleDownloads = "Stale Downloads"
    case desktopClutter = "Desktop Clutter"

    var id: String { rawValue }
}

enum SmartCleanCategory: String, CaseIterable, Identifiable {
    case oldScreenshots = "Old Screenshots"
    case staleDownloads = "Stale Downloads"
    case desktopClutter = "Desktop Clutter"
    case archaeology = "File Archaeology"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .oldScreenshots:
            return "Screenshots untouched for 30+ days"
        case .staleDownloads:
            return "Downloads untouched for 45+ days"
        case .desktopClutter:
            return "Desktop files older than 14 days"
        case .archaeology:
            return "Files untouched for 6+ months"
        }
    }
}

struct FileItem: Identifiable, Hashable {
    let path: String
    let size: Int64
    let modifiedAt: Date
    let category: ScanCategory

    var id: String { path }

    var fileName: String {
        URL(fileURLWithPath: path).lastPathComponent
    }

    var directoryName: String {
        URL(fileURLWithPath: path).deletingLastPathComponent().lastPathComponent
    }
}

struct DuplicateGroup: Identifiable, Hashable {
    let id = UUID()
    let hash: String
    let items: [FileItem]

    var keeper: FileItem? {
        items.max(by: { $0.modifiedAt < $1.modifiedAt })
    }

    var duplicatesOnly: [FileItem] {
        guard let keep = keeper else { return items }
        return items.filter { $0.path != keep.path }
    }

    var potentialSavings: Int64 {
        duplicatesOnly.reduce(0) { $0 + $1.size }
    }
}

struct QuickWin: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let estimatedSpace: Int64
    let estimatedSeconds: Int
    let aiScore: Int
    let candidatePaths: [String]
}

struct SmartBucket: Identifiable {
    let id = UUID()
    let category: SmartCleanCategory
    let files: [FileItem]

    var totalSize: Int64 {
        files.reduce(0) { $0 + $1.size }
    }
}

struct ScanResult {
    var tempFiles: [FileItem] = []
    var cacheFiles: [FileItem] = []
    var duplicateGroups: [DuplicateGroup] = []
    var largeFiles: [FileItem] = []
    var developerFiles: [FileItem] = []

    var archaeologyFiles: [FileItem] = []
    var oldScreenshots: [FileItem] = []
    var staleDownloads: [FileItem] = []
    var desktopClutter: [FileItem] = []

    var totalSavingsCandidate: Int64 {
        let direct = tempFiles.reduce(0) { $0 + $1.size } + cacheFiles.reduce(0) { $0 + $1.size }
        let duplicates = duplicateGroups.reduce(0) { $0 + $1.potentialSavings }
        let smart = oldScreenshots.reduce(0) { $0 + $1.size } +
            staleDownloads.reduce(0) { $0 + $1.size } +
            desktopClutter.reduce(0) { $0 + $1.size } +
            archaeologyFiles.reduce(0) { $0 + $1.size }
        return direct + duplicates + smart
    }

    var allFiles: [FileItem] {
        var seen: Set<String> = []
        let flattened = tempFiles + cacheFiles + largeFiles + developerFiles + archaeologyFiles + oldScreenshots + staleDownloads + desktopClutter
        return flattened.filter { seen.insert($0.path).inserted }
    }
}

extension Int64 {
    var prettySize: String {
        ByteCountFormatter.string(fromByteCount: self, countStyle: .file)
    }
}

extension Date {
    func isOlderThan(days: Int) -> Bool {
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) else { return false }
        return self < cutoff
    }
}
