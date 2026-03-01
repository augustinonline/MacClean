import AppKit

let width = 1024
let height = 1024
let size = NSSize(width: width, height: height)

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: width,
    pixelsHigh: height,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fatalError("bitmap init failed")
}

NSGraphicsContext.saveGraphicsState()
guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else {
    fatalError("graphics context init failed")
}
NSGraphicsContext.current = ctx

let rect = NSRect(origin: .zero, size: size)
let rounded = NSBezierPath(roundedRect: rect.insetBy(dx: 40, dy: 40), xRadius: 220, yRadius: 220)
let gradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.43, green: 0.20, blue: 0.95, alpha: 1),
    NSColor(calibratedRed: 0.98, green: 0.22, blue: 0.64, alpha: 1),
    NSColor(calibratedRed: 0.20, green: 0.50, blue: 0.98, alpha: 1),
    NSColor(calibratedRed: 0.13, green: 0.76, blue: 0.53, alpha: 1)
])!
gradient.draw(in: rounded, angle: 38)

let glow = NSBezierPath(ovalIn: NSRect(x: 220, y: 610, width: 530, height: 280))
NSColor.white.withAlphaComponent(0.16).setFill()
glow.fill()

let symbol = NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil)!
let symbolConfig = NSImage.SymbolConfiguration(pointSize: 430, weight: .bold)
let symbolTinted = symbol.withSymbolConfiguration(symbolConfig)!
NSColor.white.set()
symbolTinted.draw(in: NSRect(x: 220, y: 215, width: 584, height: 584))

let badge = NSBezierPath(ovalIn: NSRect(x: 650, y: 130, width: 210, height: 210))
NSColor(calibratedRed: 0.08, green: 0.85, blue: 0.48, alpha: 1).setFill()
badge.fill()

let check = NSImage(systemSymbolName: "checkmark", accessibilityDescription: nil)!
let checkConfig = NSImage.SymbolConfiguration(pointSize: 130, weight: .black)
let checkTinted = check.withSymbolConfiguration(checkConfig)!
NSColor.white.set()
checkTinted.draw(in: NSRect(x: 686, y: 170, width: 132, height: 132))

ctx.flushGraphics()
NSGraphicsContext.restoreGraphicsState()

guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fatalError("png conversion failed")
}

let out = URL(fileURLWithPath: "/Users/augustinonlinegmail.com/Documents/Playground/TempTidyMac/BuildAssets/AppIcon-1024.png")
try pngData.write(to: out)
print("Wrote \(out.path)")
