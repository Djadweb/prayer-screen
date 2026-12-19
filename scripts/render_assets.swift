#!/usr/bin/env swift
// Renders PrayerScreen branding assets (logo, app icon, wordmark) from vector code.
// Usage: swift scripts/render_assets.swift   (run from the repo root)
import AppKit
import CoreText

let design: CGFloat = 1024
let root = FileManager.default.currentDirectoryPath
let assets = "\(root)/assets/logo"
let iconset = "\(root)/assets/AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: assets, withIntermediateDirectories: true)
try? FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)

// MARK: - Palette

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255,
            green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255,
            alpha: alpha)
}

let goldLight = color(0xF6D68E)
let gold = color(0xE8B45A)
let goldDeep = color(0xC08A3E)
let midnightTop = color(0x0E1630)
let midnightBottom = color(0x1B2450)

let goldGradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                              colors: [goldLight, gold, goldDeep] as CFArray,
                              locations: [0, 0.55, 1])!

let bgGradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                            colors: [midnightTop, midnightBottom] as CFArray,
                            locations: [0, 1])!

// MARK: - Geometry (design space 1024x1024, origin top-left after flip)

let crescentOuter = CGRect(x: 130, y: 255, width: 600, height: 600)   // center (430, 555), r 300
let crescentCut = CGRect(x: 247, y: 107, width: 636, height: 636)     // center (565, 425), r 318

func starPath(center: CGPoint, outer: CGFloat, inner: CGFloat) -> CGPath {
    let path = CGMutablePath()
    for i in 0..<16 {
        let angle = CGFloat(i) * .pi / 8 - .pi / 2
        let radius = i % 2 == 0 ? outer : inner
        let point = CGPoint(x: center.x + cos(angle) * radius,
                            y: center.y + sin(angle) * radius)
        if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
    }
    path.closeSubpath()
    return path
}

func circlePath(center: CGPoint, radius: CGFloat, clockwise: Bool) -> CGPath {
    let path = CGMutablePath()
    path.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: clockwise)
    path.closeSubpath()
    return path
}

/// Crescent between two overlapping discs: outer disc minus the offset cut disc.
func lunePath(outer: CGRect, cut: CGRect) -> CGPath {
    let c1 = CGPoint(x: outer.midX, y: outer.midY)
    let r1 = outer.width / 2
    let c2 = CGPoint(x: cut.midX, y: cut.midY)
    let r2 = cut.width / 2
    let d = hypot(c2.x - c1.x, c2.y - c1.y)
    let a = (d * d + r1 * r1 - r2 * r2) / (2 * d)
    let h = sqrt(max(0, r1 * r1 - a * a))
    let ux = (c2.x - c1.x) / d, uy = (c2.y - c1.y) / d
    let mid = CGPoint(x: c1.x + a * ux, y: c1.y + a * uy)
    let p1 = CGPoint(x: mid.x - h * uy, y: mid.y + h * ux)
    let p2 = CGPoint(x: mid.x + h * uy, y: mid.y - h * ux)
    let a1o = atan2(p1.y - c1.y, p1.x - c1.x), a2o = atan2(p2.y - c1.y, p2.x - c1.x)
    let a1i = atan2(p1.y - c2.y, p1.x - c2.x), a2i = atan2(p2.y - c2.y, p2.x - c2.x)

    // Probe points: one deep in the crescent, one in the bay.
    let thick = CGPoint(x: c1.x + (c1.x - c2.x) / d * r1 * 0.8,
                        y: c1.y + (c1.y - c2.y) / d * r1 * 0.8)
    let bay = CGPoint(x: c1.x + ux * r1 * 0.4, y: c1.y + uy * r1 * 0.4)

    for outerCW in [false, true] {
        for innerCW in [false, true] {
            let path = CGMutablePath()
            path.move(to: p1)
            path.addArc(center: c1, radius: r1, startAngle: a1o, endAngle: a2o, clockwise: outerCW)
            path.addArc(center: c2, radius: r2, startAngle: a2i, endAngle: a1i, clockwise: innerCW)
            path.closeSubpath()
            if path.contains(thick, using: .winding), !path.contains(bay, using: .winding) {
                return path
            }
        }
    }
    fatalError("no lune")
}

let crescentPath = lunePath(outer: crescentOuter, cut: crescentCut)
let star = starPath(center: CGPoint(x: 706, y: 296), outer: 92, inner: 42)

func drawMark(in ctx: CGContext, scale: CGFloat, offset: CGPoint = .zero) {
    ctx.saveGState()
    ctx.translateBy(x: offset.x, y: offset.y)
    ctx.scaleBy(x: scale, y: scale)

    // Crescent.
    ctx.saveGState()
    ctx.addPath(crescentPath)
    ctx.clip(using: .winding)
    ctx.drawLinearGradient(goldGradient,
                           start: CGPoint(x: 260, y: 760),
                           end: CGPoint(x: 700, y: 300),
                           options: [])
    ctx.restoreGState()

    // Eight-pointed star.
    ctx.saveGState()
    ctx.addPath(star)
    ctx.clip()
    ctx.drawLinearGradient(goldGradient,
                           start: CGPoint(x: 610, y: 390),
                           end: CGPoint(x: 780, y: 220),
                           options: [])
    ctx.restoreGState()

    ctx.restoreGState()
}

// MARK: - Context

func makeContext(width: Int, height: Int) -> CGContext {
    let ctx = CGContext(data: nil, width: width, height: height,
                        bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    // Flip to a top-left origin design space.
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func savePNG(_ ctx: CGContext, to path: String) {
    let image = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: image)
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: path))
    print("wrote \(path)")
}

// MARK: - App icon

func drawIcon(_ ctx: CGContext) {
    let tile = CGRect(x: 100, y: 108, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

    // Soft drop shadow under the tile.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 14), blur: 30, color: color(0x000000, 0.38))
    ctx.addPath(tilePath)
    ctx.setFillColor(midnightTop)
    ctx.fillPath()
    ctx.restoreGState()

    // Midnight gradient face.
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    ctx.drawLinearGradient(bgGradient,
                           start: CGPoint(x: 512, y: 108),
                           end: CGPoint(x: 512, y: 932),
                           options: [])
    // Warm glow behind the mark.
    let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                          colors: [color(0xE8B45A, 0.16), color(0xE8B45A, 0)] as CFArray,
                          locations: [0, 1])!
    ctx.drawRadialGradient(glow,
                           startCenter: CGPoint(x: 520, y: 500), startRadius: 0,
                           endCenter: CGPoint(x: 520, y: 500), endRadius: 470,
                           options: [])
    ctx.restoreGState()

    // Hairline inner border.
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: tile.insetBy(dx: 1.5, dy: 1.5), cornerWidth: 184, cornerHeight: 184, transform: nil))
    ctx.setStrokeColor(color(0xF6D68E, 0.18))
    ctx.setLineWidth(3)
    ctx.strokePath()
    ctx.restoreGState()

    // Mark, optically centered in the tile. Mark bbox: x 130..798, y 204..855 (center 464, 530).
    let markScale: CGFloat = 0.68
    drawMark(in: ctx, scale: markScale,
             offset: CGPoint(x: 512 - 464 * markScale, y: 512 - 530 * markScale))
}

// Render the icon at every iconset size directly from vectors.
let iconSizes: [(Int, String)] = [
    (16, "icon_16x16.png"), (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"), (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"), (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"), (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"), (1024, "icon_512x512@2x.png"),
]
for (px, name) in iconSizes {
    let ctx = makeContext(width: px, height: px)
    ctx.scaleBy(x: CGFloat(px) / design, y: CGFloat(px) / design)
    drawIcon(ctx)
    savePNG(ctx, to: "\(iconset)/\(name)")
}

// Full-size icon PNG for the site / README.
let iconMaster = makeContext(width: 1024, height: 1024)
drawIcon(iconMaster)
savePNG(iconMaster, to: "\(assets)/icon.png")

// Transparent mark at 1024.
let markMaster = makeContext(width: 1024, height: 1024)
drawMark(in: markMaster, scale: 1)
savePNG(markMaster, to: "\(assets)/logo.png")

// MARK: - Wordmark

func registerFonts() {
    for name in ["Amiri-Regular.ttf", "ReemKufi.ttf"] {
        let url = URL(fileURLWithPath: "\(root)/Resources/Fonts/\(name)")
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

registerFonts()

func wordmarkLayout() -> (NSAttributedString, NSAttributedString)? {
    let title = NSMutableAttributedString(
        string: "PrayerScreen",
        attributes: [.font: NSFont(name: "AvenirNext-Medium", size: 150) ?? NSFont.systemFont(ofSize: 150, weight: .medium),
                     .foregroundColor: NSColor(cgColor: gold)!])
    let arabic = NSAttributedString(
        string: "وقت الصلاة",
        attributes: [.font: NSFont(name: "Amiri", size: 84) ?? NSFont.systemFont(ofSize: 84),
                     .foregroundColor: NSColor(cgColor: goldLight)!])
    return (title, arabic)
}

if let (title, arabic) = wordmarkLayout() {
    let width: CGFloat = 2600, height: CGFloat = 620
    let ctx = makeContext(width: Int(width), height: Int(height))

    // Mark to the left (drawn in the flipped, top-left design space).
    drawMark(in: ctx, scale: 0.46, offset: CGPoint(x: 40, y: 60))

    // Text needs an upright (bottom-left origin) space: undo the flip locally.
    ctx.saveGState()
    ctx.translateBy(x: 0, y: height)
    ctx.scaleBy(x: 1, y: -1)
    let gctx = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = gctx
    title.draw(at: NSPoint(x: 560, y: 300))
    arabic.draw(at: NSPoint(x: 566, y: 170))
    NSGraphicsContext.restoreGraphicsState()
    ctx.restoreGState()
    savePNG(ctx, to: "\(assets)/wordmark.png")
}

print("done")
