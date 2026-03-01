# Aurora Cleaner User Manual

## 1. Overview
Aurora Cleaner helps you safely clean unnecessary files on macOS:
- Temp files
- Cache files
- Duplicate files
- Large files
- Developer artifacts
- Smart clean categories (old screenshots, stale downloads, desktop clutter, old untouched files)

All removals are sent to **Trash** (not permanently deleted).

## 1.1 Screenshots
### Dashboard
![Dashboard](docs/screenshots/dashboard.png)

### Duplicates
![Duplicates](docs/screenshots/duplicates.png)

### Large Files
![Large Files](docs/screenshots/large-files.png)

### Smart Clean
![Smart Clean](docs/screenshots/smart-clean.png)

## 2. Installation
### Option A: From app bundle
1. Open `Aurora Cleaner.app`.
2. Drag it to `Applications`.
3. Launch from `Applications` or Launchpad.

### Option B: From DMG
1. Open the `.dmg` installer.
2. Drag `Aurora Cleaner.app` into `Applications`.
3. Eject the DMG and launch the app.

## 3. First Launch and Permissions
On first use, macOS may ask for permissions.

Recommended:
1. Allow requested file access prompts.
2. If scan results look incomplete, grant **Full Disk Access**:
   - `System Settings` -> `Privacy & Security` -> `Full Disk Access`
   - Enable access for `Aurora Cleaner`
   - Restart the app

## 4. Main Interface
Aurora Cleaner has four views:

## Dashboard
- Shows scan status and key recovery stats.
- Displays **Quick Wins** suggestions with estimated cleanup time and space.
- Includes quick actions and developer artifact selection.

## Duplicates
- Shows duplicate groups detected by hash.
- Expand groups to inspect files.
- Use `Select` to choose duplicate copies while keeping the latest file.

## Large Files
- Use the size threshold slider to filter large files.
- Select/unselect files directly in the list.

## Smart Clean
- Category cards:
  - Old Screenshots
  - Stale Downloads
  - Desktop Clutter
  - File Archaeology
- Select by category, then review before deleting.

## 5. Typical Cleanup Workflow
1. Click `Run Full Scan`.
2. Review `Quick Wins` and category insights.
3. Select files in any view.
4. Click `Review & Remove`.
5. In the review sheet:
   - Toggle each file checkbox
   - Use `Select All` / `Select None` if needed
   - Confirm with `Move Selected to Trash`
6. Cleanup completes and success animation appears.

## 6. File Review Before Deletion
Aurora Cleaner always supports per-file control before deletion:
- Every selected file is listed in the review sheet.
- You can deselect any file before confirmation.
- The sheet shows selected count and total size.

## 7. Safety and Recovery
- Deleted files are moved to **Trash**.
- To restore files:
  1. Open Trash
  2. Right-click file
  3. Choose `Put Back`

## 8. Tips for Better Results
- Run scans after large installs/uninstalls.
- Use Smart Clean weekly for stale file control.
- Use Duplicates after imports/transfers.
- Increase Large Files threshold to focus only on big space gains.

## 9. Troubleshooting
### App does not open
- Right-click app -> `Open`
- If blocked, remove quarantine attribute:
```bash
xattr -dr com.apple.quarantine /Applications/Aurora\ Cleaner.app
```

### Fewer files found than expected
- Grant Full Disk Access and rerun scan.

### Cannot remove some files
- Some files are in use or protected by macOS.
- Close related apps and retry.

## 10. Version and Support
Repository:
- <https://github.com/augustinonline/MacClean>

For updates, pull latest code and rebuild/reinstall the app.
