// Draws Resources/AppIcon.icns, the menu bar template images and docs/icon.png: a tall
// capture frame around the Monkey King's staff. Run from the repo root: swift scripts/make-icon.swift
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

/// The top and bottom ends of a tall frame, open at the sides.
func frameEnds(_ rect: CGRect, leg: CGFloat, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    for (y, dy) in [(rect.minY, CGFloat(1)), (rect.maxY, -1)] {
        path.move(to: CGPoint(x: rect.minX, y: y + dy * leg))
        path.addArc(tangent1End: CGPoint(x: rect.minX, y: y), tangent2End: CGPoint(x: rect.midX, y: y), radius: radius)
        path.addArc(tangent1End: CGPoint(x: rect.maxX, y: y), tangent2End: CGPoint(x: rect.maxX, y: y + dy * leg), radius: radius)
        path.addLine(to: CGPoint(x: rect.maxX, y: y + dy * leg))
    }
    return path
}

func appIcon() -> CGImage {
    let ctx = context(1024)
    let shape = rounded(CGRect(x: 100, y: 100, width: 824, height: 824), 185)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.3))
    ctx.addPath(shape)
    ctx.setFillColor(color(0xF6F3EC))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.addPath(frameEnds(CGRect(x: 336, y: 232, width: 352, height: 560), leg: 130, radius: 80))
    ctx.setStrokeColor(color(0x17181C))
    ctx.setLineWidth(68)
    ctx.setLineCap(.round)
    ctx.strokePath()

    let staff = CGRect(x: 457, y: 342, width: 110, height: 340)
    ctx.addPath(rounded(staff, 34))
    ctx.clip()
    ctx.setFillColor(color(0xFFC44D))
    ctx.fill(staff)
    ctx.setFillColor(color(0xE0392E))
    ctx.fill(staff.insetBy(dx: 0, dy: 74))
    return ctx.makeImage()!
}

/// Black on transparent on an 18-point grid. macOS tints it for light and dark menu bars.
func menuIcon(_ size: Int) -> CGImage {
    let ctx = context(size)
    ctx.scaleBy(x: CGFloat(size) / 18, y: CGFloat(size) / 18)
    ctx.addPath(frameEnds(CGRect(x: 4, y: 2, width: 10, height: 14), leg: 3.5, radius: 2))
    ctx.setStrokeColor(color(0x000000))
    ctx.setLineWidth(2)
    ctx.setLineCap(.round)
    ctx.strokePath()
    ctx.addPath(rounded(CGRect(x: 7.5, y: 5, width: 3, height: 8), 1))
    ctx.setFillColor(color(0x000000))
    ctx.fillPath()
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
