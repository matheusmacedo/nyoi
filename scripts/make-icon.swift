// Draws Resources/AppIcon.icns, the menu bar template images and docs/icon.png: a camera
// viewfinder over a page too long to fit. Run from the repo root: swift scripts/make-icon.swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let resources = root.appendingPathComponent("Resources")
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("make-icon: \(message)\n".utf8))
    exit(1)
}

func writePNG(_ image: CGImage, to url: URL) {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fail("can't write \(url.path)")
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fail("can't write \(url.path)") }
}

func context(_ size: Int) -> CGContext {
    guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { fail("can't make a context") }
    ctx.interpolationQuality = .high
    return ctx
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

/// Four viewfinder corners around `rect`.
func corners(_ rect: CGRect, arm: CGFloat, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    for (x, dx) in [(rect.minX, CGFloat(1)), (rect.maxX, -1)] {
        for (y, dy) in [(rect.minY, CGFloat(1)), (rect.maxY, -1)] {
            path.move(to: CGPoint(x: x, y: y + dy * arm))
            path.addArc(tangent1End: CGPoint(x: x, y: y), tangent2End: CGPoint(x: x + dx * arm, y: y), radius: radius)
            path.addLine(to: CGPoint(x: x + dx * arm, y: y))
        }
    }
    return path
}

func appIcon() -> CGImage {
    let ctx = context(1024)
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = rounded(tile, 185)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.35))
    ctx.addPath(shape)
    ctx.setFillColor(color(0x0F5C5A))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.addPath(shape)
    ctx.clip()
    let background = CGGradient(colorsSpace: space, colors: [color(0x1FA394), color(0x0B4A50)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(background, start: CGPoint(x: 512, y: tile.maxY), end: CGPoint(x: 512, y: tile.minY), options: [])

    // The page starts inside the tile and runs off the bottom.
    let page = CGRect(x: 352, y: 0, width: 320, height: 812)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 30, color: color(0x000000, 0.3))
    ctx.addPath(rounded(page, 34))
    ctx.setFillColor(color(0xFBF7EF))
    ctx.fillPath()
    ctx.restoreGState()

    func bar(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ hex: UInt32) {
        ctx.addPath(rounded(CGRect(x: x, y: y, width: width, height: height), min(height / 2, 20)))
        ctx.setFillColor(color(hex))
        ctx.fillPath()
    }
    bar(394, 728, 150, 36, 0x0F5C5A)
    bar(394, 672, 236, 22, 0xC9D3CC)
    bar(394, 628, 190, 22, 0xC9D3CC)
    bar(394, 436, 236, 156, 0xF6B44B)
    bar(394, 380, 236, 22, 0xC9D3CC)
    bar(394, 336, 236, 22, 0xC9D3CC)
    bar(394, 292, 160, 22, 0xC9D3CC)
    bar(394, 112, 236, 140, 0x8CCFC2)

    ctx.addPath(corners(CGRect(x: 252, y: 312, width: 520, height: 400), arm: 118, radius: 44))
    ctx.setStrokeColor(color(0xFF5A45))
    ctx.setLineWidth(46)
    ctx.setLineCap(.round)
    ctx.strokePath()
    return ctx.makeImage()!
}

/// Black on transparent on an 18-point grid. macOS tints it for light and dark menu bars.
func menuIcon(_ size: Int) -> CGImage {
    let ctx = context(size)
    ctx.scaleBy(x: CGFloat(size) / 18, y: CGFloat(size) / 18)
    ctx.addPath(rounded(CGRect(x: 6, y: 1, width: 6, height: 16), 1.5))
    ctx.setFillColor(color(0x000000))
    ctx.fillPath()
    ctx.addPath(corners(CGRect(x: 2, y: 4, width: 14, height: 10), arm: 2.5, radius: 1))
    ctx.setStrokeColor(color(0x000000))
    ctx.setLineWidth(1.5)
    ctx.strokePath()
    return ctx.makeImage()!
}

func scaled(_ image: CGImage, to size: Int) -> CGImage {
    let ctx = context(size)
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
    return ctx.makeImage()!
}

let icon = appIcon()
writePNG(scaled(icon, to: 512), to: root.appendingPathComponent("docs/icon.png"))
writePNG(menuIcon(18), to: resources.appendingPathComponent("MenuBarIcon.png"))
writePNG(menuIcon(36), to: resources.appendingPathComponent("MenuBarIcon@2x.png"))

let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    writePNG(scaled(icon, to: base), to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    writePNG(scaled(icon, to: base * 2), to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", resources.appendingPathComponent("AppIcon.icns").path]
try! iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fail("iconutil failed") }
print("Wrote AppIcon.icns, MenuBarIcon.png, MenuBarIcon@2x.png and docs/icon.png")
