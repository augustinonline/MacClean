import AppKit
import Foundation
import SwiftUI

func savePNG(_ image: NSImage, to path: String) throws {
    guard
        let tiff = image.tiffRepresentation,
        let rep = NSBitmapImageRep(data: tiff),
        let png = rep.representation(using: .png, properties: [:])
    else {
        throw NSError(domain: "screenshot", code: 1)
    }
    try png.write(to: URL(fileURLWithPath: path))
}

@main
struct ScreenshotGenerator {
    static func main() throws {
        let now = Date()
        let tempFiles: [FileItem] = [
            FileItem(path: "/Users/demo/Library/Caches/temp-1.log", size: 54_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*10), category: .temp),
            FileItem(path: "/private/var/folders/demo/session.cache", size: 21_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*22), category: .temp)
        ]

        let cacheFiles: [FileItem] = [
            FileItem(path: "/Users/demo/Library/Caches/com.browser/cache.db", size: 320_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*45), category: .cache),
            FileItem(path: "/Users/demo/Library/Caches/com.editor/blob.data", size: 140_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*28), category: .cache)
        ]

        let duplicateA = FileItem(path: "/Users/demo/Downloads/video-copy-1.mp4", size: 190_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*18), category: .duplicates)
        let duplicateB = FileItem(path: "/Users/demo/Desktop/video-copy-2.mp4", size: 190_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*30), category: .duplicates)
        let duplicateC = FileItem(path: "/Users/demo/Documents/video-copy-3.mp4", size: 190_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*60), category: .duplicates)

        let largeFiles: [FileItem] = [
            FileItem(path: "/Users/demo/Downloads/archive-final-v8.zip", size: 1_200_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*11), category: .large),
            FileItem(path: "/Users/demo/Documents/product-demo.mov", size: 850_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*25), category: .large),
            FileItem(path: "/Users/demo/Desktop/ios-build.ipa", size: 440_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*7), category: .large)
        ]

        let devFiles: [FileItem] = [
            FileItem(path: "/Users/demo/Projects/app/node_modules/core/index.js", size: 640_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*20), category: .developer),
            FileItem(path: "/Users/demo/Library/Developer/Xcode/DerivedData/App-xyz/Build/Products/app", size: 920_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*14), category: .developer)
        ]

        let oldScreenshots: [FileItem] = [
            FileItem(path: "/Users/demo/Desktop/Screenshot 2025-03-01 at 9.11.32 PM.png", size: 5_500_000, modifiedAt: now.addingTimeInterval(-60*60*24*120), category: .oldScreenshots)
        ]

        let staleDownloads: [FileItem] = [
            FileItem(path: "/Users/demo/Downloads/old-manual.pdf", size: 26_000_000, modifiedAt: now.addingTimeInterval(-60*60*24*80), category: .staleDownloads)
        ]

        let desktopClutter: [FileItem] = [
            FileItem(path: "/Users/demo/Desktop/todo-export.csv", size: 2_300_000, modifiedAt: now.addingTimeInterval(-60*60*24*17), category: .desktopClutter)
        ]

        let archaeology: [FileItem] = [
            FileItem(path: "/Users/demo/Documents/legacy-proposal-v2.pages", size: 18_400_000, modifiedAt: now.addingTimeInterval(-60*60*24*320), category: .archaeology)
        ]

        let result = ScanResult(
            tempFiles: tempFiles,
            cacheFiles: cacheFiles,
            duplicateGroups: [DuplicateGroup(hash: "abc123", items: [duplicateA, duplicateB, duplicateC])],
            largeFiles: largeFiles,
            developerFiles: devFiles,
            archaeologyFiles: archaeology,
            oldScreenshots: oldScreenshots,
            staleDownloads: staleDownloads,
            desktopClutter: desktopClutter
        )

        func buildViewModel() -> CleanerViewModel {
            let vm = CleanerViewModel()
            vm.result = result
            vm.largeFileThresholdMB = 200
            vm.statusMessage = "Scan complete"
            vm.quickWins = [
                QuickWin(title: "Quick Flush", detail: "AI suggests temp and cache cleanup", estimatedSpace: 520_000_000, estimatedSeconds: 42, aiScore: 86, candidatePaths: tempFiles.map(\.path) + cacheFiles.map(\.path)),
                QuickWin(title: "Duplicate Collapse", detail: "Remove extra copies and keep the newest", estimatedSpace: 380_000_000, estimatedSeconds: 18, aiScore: 91, candidatePaths: [duplicateB.path, duplicateC.path]),
                QuickWin(title: "Dev Artifact Sweep", detail: "node_modules, build outputs, Xcode DerivedData", estimatedSpace: 1_560_000_000, estimatedSeconds: 75, aiScore: 95, candidatePaths: devFiles.map(\.path)),
                QuickWin(title: "Time Capsule Recovery", detail: "Untouched files older than 6 months", estimatedSpace: 150_000_000, estimatedSeconds: 24, aiScore: 82, candidatePaths: archaeology.map(\.path))
            ]
            vm.selectedPaths = Set<String>([duplicateB.path, staleDownloads[0].path, devFiles[0].path])
            return vm
        }

        let outDir = "/Users/augustinonlinegmail.com/Documents/Playground/docs/screenshots"
        try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

        let captures: [(AppTab, String)] = [
            (.dashboard, "dashboard.png"),
            (.duplicates, "duplicates.png"),
            (.largeFiles, "large-files.png"),
            (.smartClean, "smart-clean.png")
        ]

        for (tab, fileName) in captures {
            let vm = buildViewModel()
            let view = ContentView(initialTab: tab)
                .environmentObject(vm)
                .frame(width: 1440, height: 900)

            let renderer = ImageRenderer(content: view)
            renderer.scale = 2

            guard let image = renderer.nsImage else {
                throw NSError(domain: "screenshot", code: 2)
            }

            try savePNG(image, to: "\(outDir)/\(fileName)")
            print("wrote \(fileName)")
        }
    }
}
