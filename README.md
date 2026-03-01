# MacClean (Aurora Cleaner)

A colorful macOS cleaner app built with SwiftUI to find and remove unwanted files safely.

## What it does
- Scans and suggests cleanup for:
  - Temp files
  - Cache files
  - Duplicate files (hash-based)
  - Large files
  - Developer artifacts (`node_modules`, build outputs, Xcode `DerivedData`)
  - Smart categories (old screenshots, stale downloads, desktop clutter, old untouched files)
- Shows **Quick Wins** with estimated cleanup time and reclaimable space.
- Requires a **review step** before deletion, with per-file selection.
- Moves files to **Trash** (safe cleanup).
- Includes animated UI (gradient background, spring interactions, confetti on cleanup).

## Project structure
- `TempTidyMac/Sources/TempTidyMacApp/`
  - `ContentView.swift` UI and main views
  - `CleanerViewModel.swift` state, selection, cleanup flow
  - `CleanerEngine.swift` scanning + deletion engine
  - `Models.swift` app models
  - `TempTidyApp.swift` app entry point
- `TempTidyMac/Package.swift` Swift Package manifest
- `TempTidyMac/FEATURE_ANALYSIS.md` feature and differentiator notes

## Requirements
- macOS 13+
- Xcode / Swift toolchain with Swift 5.10+

## Run locally
```bash
cd TempTidyMac
swift build
swift run
```

## Build app bundle manually
```bash
cd TempTidyMac
swift build
```
Then use the built binary from `.build/debug/AuroraCleaner` in your `.app` packaging workflow.

## Build DMG (example)
```bash
hdiutil create -volname "Aurora Cleaner Installer" -srcfolder <staging-folder> -ov -format UDZO AuroraCleaner.dmg
```

## GitHub
Repository: <https://github.com/augustinonline/MacClean>

## Notes
- Grant the app appropriate macOS file permissions when prompted.
- For public distribution, use code signing + notarization.
