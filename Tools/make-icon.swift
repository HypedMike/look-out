// Renders the Look Out app icon (a window looking out at a sunny landscape) into an .iconset folder.
// Usage: swift Tools/make-icon.swift <output.iconset>
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: a)
}

func linear(_ ctx: CGContext, _ colors: [CGColor], from: CGPoint, to: CGPoint) {
    let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

/// Draws the icon on a 1024×1024 canvas (origin bottom-left).
func draw(_ ctx: CGContext) {
    // macOS icon grid: 824pt rounded square centred in 1024.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

    // Drop shadow under the tile.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.35))
    ctx.addPath(tilePath); ctx.setFillColor(rgb(0x1E3A5F)); ctx.fillPath()
    ctx.restoreGState()

    // Tile background: deep evening blue → teal (the wall around the window).
    ctx.saveGState()
    ctx.addPath(tilePath); ctx.clip()
    linear(ctx, [rgb(0x24426B), rgb(0x16324F)], from: CGPoint(x: 0, y: tile.maxY), to: CGPoint(x: 0, y: tile.minY))

    // Window frame.
    let frame = CGRect(x: 232, y: 222, width: 560, height: 600)
    let framePath = CGPath(roundedRect: frame, cornerWidth: 64, cornerHeight: 64, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: rgb(0x000000, 0.4))
    ctx.addPath(framePath); ctx.setFillColor(rgb(0xF4F1EA)); ctx.fillPath()
    ctx.restoreGState()

    // The view outside (inside the frame).
    let glass = frame.insetBy(dx: 34, dy: 34)
    let glassPath = CGPath(roundedRect: glass, cornerWidth: 34, cornerHeight: 34, transform: nil)
    ctx.saveGState()
    ctx.addPath(glassPath); ctx.clip()

    // Sky.
    linear(ctx, [rgb(0x5EC8F2), rgb(0xA8E4F7), rgb(0xFFE3B8)],
           from: CGPoint(x: 0, y: glass.maxY), to: CGPoint(x: 0, y: glass.minY + 120))

    // Sun with a soft halo.
    let sun = CGPoint(x: glass.minX + 340, y: glass.minY + 330)
    let halo = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: [rgb(0xFFF4C2, 0.9), rgb(0xFFF4C2, 0)] as CFArray, locations: nil)!
    ctx.drawRadialGradient(halo, startCenter: sun, startRadius: 40, endCenter: sun, endRadius: 170, options: [])
    ctx.setFillColor(rgb(0xFFD54F))
    ctx.fillEllipse(in: CGRect(x: sun.x - 62, y: sun.y - 62, width: 124, height: 124))

    // Back hill.
    let back = CGMutablePath()
    back.move(to: CGPoint(x: glass.minX - 20, y: glass.minY + 170))
    back.addCurve(to: CGPoint(x: glass.maxX + 20, y: glass.minY + 210),
                  control1: CGPoint(x: glass.minX + 160, y: glass.minY + 300),
                  control2: CGPoint(x: glass.minX + 320, y: glass.minY + 120))
    back.addLine(to: CGPoint(x: glass.maxX + 20, y: glass.minY - 20))
    back.addLine(to: CGPoint(x: glass.minX - 20, y: glass.minY - 20))
    back.closeSubpath()
    ctx.addPath(back); ctx.setFillColor(rgb(0x7CC67A)); ctx.fillPath()

    // Front hill.
    let front = CGMutablePath()
    front.move(to: CGPoint(x: glass.minX - 20, y: glass.minY + 70))
    front.addCurve(to: CGPoint(x: glass.maxX + 20, y: glass.minY + 140),
                   control1: CGPoint(x: glass.minX + 200, y: glass.minY + 40),
                   control2: CGPoint(x: glass.minX + 300, y: glass.minY + 220))
    front.addLine(to: CGPoint(x: glass.maxX + 20, y: glass.minY - 20))
    front.addLine(to: CGPoint(x: glass.minX - 20, y: glass.minY - 20))
    front.closeSubpath()
    ctx.addPath(front); ctx.setFillColor(rgb(0x3FA35B)); ctx.fillPath()

    // Glass sheen.
    ctx.setBlendMode(.screen)
    let sheen = CGMutablePath()
    sheen.move(to: CGPoint(x: glass.minX, y: glass.maxY - 40))
    sheen.addLine(to: CGPoint(x: glass.minX + 140, y: glass.maxY))
    sheen.addLine(to: CGPoint(x: glass.minX + 230, y: glass.maxY))
    sheen.addLine(to: CGPoint(x: glass.minX, y: glass.maxY - 260))
    sheen.closeSubpath()
    ctx.addPath(sheen); ctx.setFillColor(rgb(0xFFFFFF, 0.25)); ctx.fillPath()
    ctx.setBlendMode(.normal)
    ctx.restoreGState()

    // Mullions (the cross dividing the panes).
    ctx.setFillColor(rgb(0xF4F1EA))
    ctx.fill(CGRect(x: glass.midX - 13, y: glass.minY, width: 26, height: glass.height))
    ctx.fill(CGRect(x: glass.minX, y: glass.midY - 13 + 40, width: glass.width, height: 26))

    // Window sill.
    let sill = CGRect(x: frame.minX - 40, y: frame.minY - 34, width: frame.width + 80, height: 56)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: rgb(0x000000, 0.35))
    ctx.addPath(CGPath(roundedRect: sill, cornerWidth: 22, cornerHeight: 22, transform: nil))
    ctx.setFillColor(rgb(0xE6E0D4)); ctx.fillPath()
    ctx.restoreGState()

    ctx.restoreGState()
}

let sizes: [(String, Int)] = [
    ("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64),
    ("128x128", 128), ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512),
    ("512x512", 512), ("512x512@2x", 1024),
]

for (name, px) in sizes {
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    draw(ctx)
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "\(outDir)/icon_\(name).png"))
}
print("Wrote \(outDir)")
