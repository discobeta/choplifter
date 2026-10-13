// Native asset-catalog packaging of generated art; run with swift tools/prepare_campaign_brand.swift.
import AppKit
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let assets = root.appendingPathComponent("ChopLifter/Assets.xcassets")
let brand = NSImage(contentsOf: assets.appendingPathComponent("campaign_brand.imageset/campaign_brand.png"))!
let shelf = NSImage(contentsOf: assets.appendingPathComponent("campaign_shelf.imageset/campaign_shelf.png"))!
let catalog = assets.appendingPathComponent("App Icon & Top Shelf Image.brandassets")
let files = FileManager.default.enumerator(at: catalog, includingPropertiesForKeys: nil)!
for case let url as URL in files where url.pathExtension == "png" {
    let old = NSBitmapImageRep(data: try Data(contentsOf: url))!
    let width = old.pixelsWide, height = old.pixelsHigh
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let rect = NSRect(x: 0, y: 0, width: width, height: height)
    NSColor.clear.setFill(); rect.fill(using: .copy)
    if url.lastPathComponent.hasPrefix("back_") || url.lastPathComponent.hasPrefix("shelf") {
        NSColor(calibratedRed: 0.055, green: 0.075, blue: 0.061, alpha: 1).setFill(); rect.fill()
        let brand = url.lastPathComponent.hasPrefix("shelf") ? shelf : brand
        let scale = min(CGFloat(width) / brand.size.width, CGFloat(height) / brand.size.height)
        let drawSize = NSSize(width: brand.size.width * scale, height: brand.size.height * scale)
        brand.draw(in: NSRect(x: (CGFloat(width)-drawSize.width)/2, y: (CGFloat(height)-drawSize.height)/2, width: drawSize.width, height: drawSize.height))
    }
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: url)
}
