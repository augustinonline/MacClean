import AppKit

let appPath = "/Users/augustinonlinegmail.com/Documents/Playground/TempTidyMac/Dist/Aurora Cleaner.app"
let iconPath = "/Users/augustinonlinegmail.com/Documents/Playground/TempTidyMac/BuildAssets/AppIcon-1024.png"

guard let image = NSImage(contentsOfFile: iconPath) else {
    fatalError("Cannot load icon image")
}

let ok = NSWorkspace.shared.setIcon(image, forFile: appPath, options: [])
if !ok {
    fatalError("Failed to set app icon")
}

print("Icon set for \(appPath)")
