import Foundation
import AppKit

// Generates a 1200x630 Open Graph social preview card for Equinox
let W: CGFloat = 1200
let H: CGFloat = 630
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(W),
    pixelsHigh: Int(H),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = nsCtx
let ctx = nsCtx.cgContext
let cs = CGColorSpaceCreateDeviceRGB()

// 1. Deep obsidian studio background
let bgGrad = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.02, green: 0.02, blue: 0.035, alpha: 1),
    CGColor(red: 0.05, green: 0.06, blue: 0.11, alpha: 1),
    CGColor(red: 0.02, green: 0.02, blue: 0.035, alpha: 1)
] as CFArray, locations: [0, 0.5, 1])!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])

// Ambient amber-orange & spatial teal glows
let g1 = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.32),
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(g1, startCenter: CGPoint(x: 260, y: 180), startRadius: 10, endCenter: CGPoint(x: 260, y: 180), endRadius: 360, options: [])

let g2 = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.28),
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(g2, startCenter: CGPoint(x: 960, y: 450), startRadius: 10, endCenter: CGPoint(x: 960, y: 450), endRadius: 360, options: [])

func fillRounded(_ r: CGRect, radius: CGFloat, color: CGColor) {
    let p = CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setFillColor(color)
    ctx.addPath(p)
    ctx.fillPath()
}

func drawText(_ str: String, at pt: CGPoint, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = .white) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color
    ]
    (str as NSString).draw(at: pt, withAttributes: attrs)
}

// 2. Left editorial copy
fillRounded(CGRect(x: 72, y: 470, width: 220, height: 34), radius: 17, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.16))
drawText("macOS 14.2+ · Free & Open Source", at: CGPoint(x: 88, y: 478), size: 13, weight: .semibold, color: NSColor(red: 0.35, green: 0.92, blue: 0.86, alpha: 1))

drawText("Equinox", at: CGPoint(x: 72, y: 365), size: 74, weight: .heavy, color: .white)
drawText("Equalizer & Sound Effects", at: CGPoint(x: 72, y: 300), size: 36, weight: .bold, color: NSColor(red: 1.0, green: 0.48, blue: 0.28, alpha: 1))
drawText("for your Mac.", at: CGPoint(x: 72, y: 252), size: 36, weight: .bold, color: NSColor(white: 0.92, alpha: 1))

drawText("10-band EQ · 8 real-time effects · 20 3D spatial environments", at: CGPoint(x: 72, y: 184), size: 19, weight: .medium, color: NSColor(white: 0.65, alpha: 1))
drawText("No virtual drivers · Menu bar first · By tonywei92", at: CGPoint(x: 72, y: 152), size: 17, weight: .regular, color: NSColor(white: 0.52, alpha: 1))

// 3. Right glowing 10-band EQ console card
let card = CGRect(x: 720, y: 120, width: 410, height: 390)
fillRounded(card, radius: 26, color: CGColor(red: 0.07, green: 0.08, blue: 0.13, alpha: 0.92))
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.14))
ctx.setLineWidth(1.5)
ctx.addPath(CGPath(roundedRect: card, cornerWidth: 26, cornerHeight: 26, transform: nil))
ctx.strokePath()

let levels: [CGFloat] = [0.76, 0.84, 0.62, 0.44, 0.38, 0.54, 0.68, 0.80, 0.72, 0.60]
let startX: CGFloat = card.minX + 34
let trackY: CGFloat = card.minY + 60
let trackH: CGFloat = 260
let barGrad = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 1),
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 1)
] as CFArray, locations: [0, 1])!

for i in 0..<10 {
    let bx = startX + CGFloat(i) * 36
    fillRounded(CGRect(x: bx, y: trackY, width: 12, height: trackH), radius: 6, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))

    let fh = trackH * levels[i]
    let fillRect = CGRect(x: bx, y: trackY, width: 12, height: fh)
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: fillRect, cornerWidth: 6, cornerHeight: 6, transform: nil))
    ctx.clip()
    ctx.drawLinearGradient(barGrad, start: CGPoint(x: bx, y: trackY + trackH), end: CGPoint(x: bx, y: trackY), options: [])
    ctx.restoreGState()

    fillRounded(CGRect(x: bx - 4, y: trackY + fh - 8, width: 20, height: 16), radius: 5, color: CGColor(red: 0.96, green: 0.96, blue: 0.98, alpha: 1))
}

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: "website/public/og-image.png"))
print("Wrote website/public/og-image.png")
