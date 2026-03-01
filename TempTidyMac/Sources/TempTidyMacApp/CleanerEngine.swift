import CryptoKit
import Foundation

final class CleanerEngine {
    private let fileManager = FileManager.default
    private let maxDuplicateScanBytes: Int64 = 2_200_000_000

    func scan() async -> ScanResult {
        async let tempFiles = scanTempFiles()
        async let cacheFiles = scanCacheFiles()
        async let duplicates = scanDuplicates()
        async let large = scanLargeFiles()
        async let developer = scanDeveloperFiles()
        async let smart = scanSmartCategories()

        let smartResult = await smart
        return await ScanResult(
            tempFiles: tempFiles,
            cacheFiles: cacheFiles,
            duplicateGroups: duplicates,
            largeFiles: large,
            developerFiles: developer,
            archaeologyFiles: smartResult.archaeology,
            oldScreenshots: smartResult.oldScreenshots,
            staleDownloads: smartResult.staleDownloads,
            desktopClutter: smartResult.desktopClutter
        )
    }

    func delete(_ items: [FileItem]) -> Int {
        var deletedCount = 0
        for item in items {
            let url = URL(fileURLWithPath: item.path)
            do {
                var result: NSURL?
                try fileManager.trashItem(at: url, resultingItemURL: &result)
                deletedCount += 1
            } catch {
                continue
            }
        }
        return deletedCount
    }

    private func scanTempFiles() async -> [FileItem] {
        let tempRoot = URL(fileURLWithPath: NSTemporaryDirectory())
        return collectFiles(
            in: [tempRoot],
            category: .temp,
            maxFiles: 2_000,
            includeHidden: true,
            newerThanDays: nil,
            minimumSizeBytes: 8 * 1024
        )
    }

    private func scanCacheFiles() async -> [FileItem] {
        let home = fileManager.homeDirectoryForCurrentUser
        let cacheRoot = home.appendingPathComponent("Library/Caches", isDirectory: true)
        return collectFiles(
            in: [cacheRoot],
            category: .cache,
            maxFiles: 3_000,
            includeHidden: true,
            newerThanDays: 2,
            minimumSizeBytes: 12 * 1024
        )
    }

    private func scanLargeFiles() async -> [FileItem] {
        let roots = personalRoots()
        return collectFiles(
            in: roots,
            category: .large,
            maxFiles: 2_800,
            includeHidden: false,
            newerThanDays: nil,
            minimumSizeBytes: 30 * 1024 * 1024
        )
    }

    private func scanDeveloperFiles() async -> [FileItem] {
        let home = fileManager.homeDirectoryForCurrentUser
        let roots = [
            home.appendingPathComponent("Library/Developer/Xcode/DerivedData", isDirectory: true),
            home.appendingPathComponent("Developer", isDirectory: true),
            home.appendingPathComponent("Documents", isDirectory: true),
            home.appendingPathComponent("Projects", isDirectory: true)
        ]

        let candidates = collectFiles(
            in: roots,
            category: .developer,
            maxFiles: 3_200,
            includeHidden: true,
            newerThanDays: nil,
            minimumSizeBytes: 40 * 1024
        )

        let signatures = ["/node_modules/", "/DerivedData/", "/build/", "/dist/", "/.next/", "/target/"]
        return candidates.filter { item in
            signatures.contains { item.path.contains($0) }
        }
    }

    private func scanSmartCategories() async -> (archaeology: [FileItem], oldScreenshots: [FileItem], staleDownloads: [FileItem], desktopClutter: [FileItem]) {
        let roots = personalRoots()
        let baseFiles = collectFiles(
            in: roots,
            category: .archaeology,
            maxFiles: 4_200,
            includeHidden: false,
            newerThanDays: nil,
            minimumSizeBytes: 24 * 1024
        )

        let downloadsPath = fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Downloads").path
        let desktopPath = fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Desktop").path

        let oldScreenshots = baseFiles
            .filter { item in
                let lower = item.fileName.lowercased()
                return (lower.contains("screenshot") || lower.contains("screen shot")) && item.modifiedAt.isOlderThan(days: 30)
            }
            .map { FileItem(path: $0.path, size: $0.size, modifiedAt: $0.modifiedAt, category: .oldScreenshots) }
            .sorted(by: { $0.size > $1.size })

        let staleDownloads = baseFiles
            .filter { $0.path.hasPrefix(downloadsPath) && $0.modifiedAt.isOlderThan(days: 45) }
            .map { FileItem(path: $0.path, size: $0.size, modifiedAt: $0.modifiedAt, category: .staleDownloads) }
            .sorted(by: { $0.size > $1.size })

        let desktopClutter = baseFiles
            .filter { $0.path.hasPrefix(desktopPath) && $0.modifiedAt.isOlderThan(days: 14) }
            .map { FileItem(path: $0.path, size: $0.size, modifiedAt: $0.modifiedAt, category: .desktopClutter) }
            .sorted(by: { $0.size > $1.size })

        let archaeology = baseFiles
            .filter { $0.modifiedAt.isOlderThan(days: 180) }
            .sorted(by: { $0.size > $1.size })

        return (archaeology, oldScreenshots, staleDownloads, desktopClutter)
    }

    private func scanDuplicates() async -> [DuplicateGroup] {
        let roots = personalRoots()
        let files = collectFiles(
            in: roots,
            category: .duplicates,
            maxFiles: 3_600,
            includeHidden: false,
            newerThanDays: nil,
            minimumSizeBytes: 180 * 1024
        )

        let sampled = throttleForDuplicateHashing(files)
        var bySize: [Int64: [FileItem]] = [:]

        for item in sampled {
            bySize[item.size, default: []].append(item)
        }

        var byHash: [String: [FileItem]] = [:]
        for (_, sameSizeItems) in bySize where sameSizeItems.count > 1 {
            for item in sameSizeItems {
                guard let hash = sha256(for: item.path) else { continue }
                byHash[hash, default: []].append(item)
            }
        }

        return byHash
            .filter { $0.value.count > 1 }
            .map { hash, items in
                DuplicateGroup(hash: hash, items: items.sorted(by: { $0.modifiedAt > $1.modifiedAt }))
            }
            .sorted(by: { $0.potentialSavings > $1.potentialSavings })
    }

    private func personalRoots() -> [URL] {
        let home = fileManager.homeDirectoryForCurrentUser
        return [
            home.appendingPathComponent("Downloads", isDirectory: true),
            home.appendingPathComponent("Documents", isDirectory: true),
            home.appendingPathComponent("Desktop", isDirectory: true)
        ]
    }

    private func throttleForDuplicateHashing(_ files: [FileItem]) -> [FileItem] {
        var selected: [FileItem] = []
        var total: Int64 = 0

        for item in files.sorted(by: { $0.size > $1.size }) {
            if total + item.size > maxDuplicateScanBytes { continue }
            selected.append(item)
            total += item.size
        }
        return selected
    }

    private func sha256(for path: String) -> String? {
        let url = URL(fileURLWithPath: path)
        guard let stream = InputStream(url: url) else { return nil }
        stream.open()
        defer { stream.close() }

        var hasher = SHA256()
        let bufferSize = 64 * 1024
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }

        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            if read < 0 { return nil }
            if read == 0 { break }
            hasher.update(bufferPointer: UnsafeRawBufferPointer(start: buffer, count: read))
        }

        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private func collectFiles(
        in roots: [URL],
        category: ScanCategory,
        maxFiles: Int,
        includeHidden: Bool,
        newerThanDays: Int?,
        minimumSizeBytes: Int64
    ) -> [FileItem] {
        var output: [FileItem] = []
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey, .isHiddenKey]

        for root in roots where fileManager.fileExists(atPath: root.path) {
            guard let enumerator = fileManager.enumerator(
                at: root,
                includingPropertiesForKeys: Array(keys),
                options: [.skipsPackageDescendants],
                errorHandler: { _, _ in true }
            ) else {
                continue
            }

            for case let fileURL as URL in enumerator {
                if output.count >= maxFiles { break }
                guard let values = try? fileURL.resourceValues(forKeys: keys) else { continue }
                guard values.isRegularFile == true else { continue }
                if includeHidden == false && values.isHidden == true { continue }

                let fileSize = Int64(values.fileSize ?? 0)
                guard fileSize >= minimumSizeBytes else { continue }

                let modifiedAt = values.contentModificationDate ?? .distantPast
                if let cutoffDays = newerThanDays,
                   let cutoffDate = Calendar.current.date(byAdding: .day, value: -cutoffDays, to: Date()),
                   modifiedAt > cutoffDate {
                    continue
                }

                output.append(FileItem(path: fileURL.path, size: fileSize, modifiedAt: modifiedAt, category: category))
            }
        }

        return output.sorted(by: { $0.size > $1.size })
    }
}
