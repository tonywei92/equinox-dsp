import Foundation
import AppKit

// Renders a crisp, Retina-quality macOS Menu Bar Popover showcase PNG
let W: CGFloat = 1440
let H: CGFloat = 1040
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

func fillRounded(_ r: CGRect, radius: CGFloat, color: CGColor) {
    let p = CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setFillColor(color)
    ctx.addPath(p)
    ctx.fillPath()
}

func strokeRounded(_ r: CGRect, radius: CGFloat, color: CGColor, width: CGFloat = 1.5) {
    let p = CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setStrokeColor(color)
    ctx.setLineWidth(width)
    ctx.addPath(p)
    ctx.strokePath()
}

func drawText(_ str: String, at pt: CGPoint, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = .white) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color
    ]
    (str as NSString).draw(at: pt, withAttributes: attrs)
}

// 1. Studio dark macOS wallpaper background
let bgGrad = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.03, green: 0.04, blue: 0.08, alpha: 1),
    CGColor(red: 0.07, green: 0.09, blue: 0.17, alpha: 1),
    CGColor(red: 0.03, green: 0.03, blue: 0.06, alpha: 1)
] as CFArray, locations: [0, 0.5, 1])!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])

// Ambient studio glows (amber-orange & spatial teal)
let glow1 = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.24),
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow1, startCenter: CGPoint(x: 420, y: 420), startRadius: 10, endCenter: CGPoint(x: 420, y: 420), endRadius: 420, options: [])

let glow2 = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.22),
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow2, startCenter: CGPoint(x: 1040, y: 580), startRadius: 10, endCenter: CGPoint(x: 1040, y: 580), endRadius: 420, options: [])

// 2. macOS Menu Bar at top
fillRounded(CGRect(x: 0, y: H - 44, width: W, height: 44), radius: 0, color: CGColor(red: 0.08, green: 0.09, blue: 0.14, alpha: 0.85))
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
ctx.fill(CGRect(x: 0, y: H - 45, width: W, height: 1))

// Highlighted Equinox menu bar pill
fillRounded(CGRect(x: W / 2 - 26, y: H - 38, width: 52, height: 32), radius: 7, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.16))
// 3 mini equalizer slider bars inside menu icon
for (idx, hOff) in [10.0, 18.0, 13.0].enumerated() {
    let bx = W / 2 - 11 + CGFloat(idx) * 9
    fillRounded(CGRect(x: bx, y: H - 30, width: 3.2, height: 16), radius: 1.6, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.9))
    fillRounded(CGRect(x: bx - 1.5, y: H - 30 + CGFloat(hOff) - 5, width: 6.2, height: 4.5), radius: 2, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
}

// 3. Popover Arrow + Floating Panel (centered, 2x scale feel: 540x880)
let popW: CGFloat = 540
let popH: CGFloat = 885
let popX: CGFloat = (W - popW) / 2
let popY: CGFloat = H - 64 - popH

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 64, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.72))
fillRounded(CGRect(x: popX, y: popY, width: popW, height: popH), radius: 22, color: CGColor(red: 0.11, green: 0.12, blue: 0.16, alpha: 0.96))
ctx.restoreGState()
strokeRounded(CGRect(x: popX, y: popY, width: popW, height: popH), radius: 22, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.14), width: 1.5)

// Popover caret triangle
let tri = CGMutablePath()
tri.move(to: CGPoint(x: W / 2 - 14, y: popY + popH))
tri.addLine(to: CGPoint(x: W / 2, y: popY + popH + 13))
tri.addLine(to: CGPoint(x: W / 2 + 14, y: popY + popH))
tri.closeSubpath()
ctx.setFillColor(CGColor(red: 0.11, green: 0.12, blue: 0.16, alpha: 0.96))
ctx.addPath(tri)
ctx.fillPath()

let pad: CGFloat = 28
let innerX = popX + pad
let innerW = popW - pad * 2
var y = popY + popH - 46

// Header: green dot + Equinox + v1.0.1 + Master toggle
fillRounded(CGRect(x: innerX, y: y + 7, width: 12, height: 12), radius: 6, color: CGColor(red: 0.20, green: 0.84, blue: 0.45, alpha: 1))
drawText("Equinox", at: CGPoint(x: innerX + 22, y: y), size: 22, weight: .bold, color: .white)
fillRounded(CGRect(x: innerX + 120, y: y + 3, width: 58, height: 22), radius: 11, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
drawText("v1.0.1", at: CGPoint(x: innerX + 130, y: y + 5), size: 13, weight: .medium, color: NSColor(white: 0.72, alpha: 1))

// Toggle switch ON
fillRounded(CGRect(x: innerX + innerW - 52, y: y + 1, width: 52, height: 28), radius: 14, color: CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 1))
fillRounded(CGRect(x: innerX + innerW - 26, y: y + 3, width: 24, height: 24), radius: 12, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))

y -= 30
drawText("Active on MacBook Pro Speakers (48000 Hz)", at: CGPoint(x: innerX, y: y), size: 14, weight: .regular, color: NSColor(white: 0.62, alpha: 1))

// Volume slider
y -= 40
drawText("Volume", at: CGPoint(x: innerX, y: y + 2), size: 13, weight: .medium, color: NSColor(white: 0.65, alpha: 1))
let volTrackX = innerX + 62
let volTrackW = innerW - 116
fillRounded(CGRect(x: volTrackX, y: y + 8, width: volTrackW, height: 6), radius: 3, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.12))
fillRounded(CGRect(x: volTrackX, y: y + 8, width: volTrackW * 0.76, height: 6), radius: 3, color: CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 1))
fillRounded(CGRect(x: volTrackX + volTrackW * 0.76 - 9, y: y + 2, width: 18, height: 18), radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
drawText("76%", at: CGPoint(x: innerX + innerW - 38, y: y + 2), size: 13, weight: .medium, color: NSColor(white: 0.65, alpha: 1))

// Preset picker row
y -= 52
fillRounded(CGRect(x: innerX, y: y, width: innerW - 92, height: 38), radius: 10, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
drawText("Electronic", at: CGPoint(x: innerX + 16, y: y + 9), size: 15, weight: .semibold, color: .white)
drawText("▾", at: CGPoint(x: innerX + innerW - 118, y: y + 9), size: 15, weight: .medium, color: NSColor(white: 0.6, alpha: 1))
fillRounded(CGRect(x: innerX + innerW - 82, y: y, width: 36, height: 38), radius: 10, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
drawText("+", at: CGPoint(x: innerX + innerW - 70, y: y + 7), size: 19, weight: .medium, color: .white)
fillRounded(CGRect(x: innerX + innerW - 38, y: y, width: 38, height: 38), radius: 10, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
drawText("↺", at: CGPoint(x: innerX + innerW - 26, y: y + 8), size: 17, weight: .medium, color: .white)

// Interactive EQ Curve + Spectrum box
y -= 192
let eqRect = CGRect(x: innerX, y: y, width: innerW, height: 172)
fillRounded(eqRect, radius: 14, color: CGColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1))
strokeRounded(eqRect, radius: 14, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.10), width: 1)

// Grid lines
for frac in [0.25, 0.5, 0.75] {
    let gy = eqRect.minY + eqRect.height * CGFloat(frac)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: frac == 0.5 ? 0.16 : 0.06))
    ctx.fill(CGRect(x: eqRect.minX + 10, y: gy, width: eqRect.width - 20, height: 1))
}

// Spectrum bars + EQ curve nodes
let gains: [CGFloat] = [5.0, 4.5, 2.0, -1.0, -1.5, 0.5, 1.5, 3.0, 4.0, 4.5]
let spec: [CGFloat] = [0.68, 0.76, 0.58, 0.42, 0.36, 0.48, 0.62, 0.70, 0.54, 0.40]
var pts: [CGPoint] = []
for i in 0..<10 {
    let t = CGFloat(i) / 9.0
    let bx = eqRect.minX + 26 + t * (eqRect.width - 52)
    let sh = spec[i] * (eqRect.height - 26)
    fillRounded(CGRect(x: bx - 10, y: eqRect.minY + 8, width: 20, height: sh), radius: 5, color: CGColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.18))
    let ny = eqRect.midY + (gains[i] / 12.0) * (eqRect.height * 0.38)
    pts.append(CGPoint(x: bx, y: ny))
}

// Smooth curve path
let curve = CGMutablePath()
curve.move(to: pts[0])
for i in 1..<pts.count {
    let prev = pts[i - 1]
    let curr = pts[i]
    let midX = (prev.x + curr.x) * 0.5
    curve.addCurve(to: curr, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: curr.y))
}
ctx.setStrokeColor(CGColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1))
ctx.setLineWidth(3.2)
ctx.addPath(curve)
ctx.strokePath()

for pt in pts {
    fillRounded(CGRect(x: pt.x - 6, y: pt.y - 6, width: 12, height: 12), radius: 6, color: CGColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1))
    strokeRounded(CGRect(x: pt.x - 6, y: pt.y - 6, width: 12, height: 12), radius: 6, color: CGColor(red: 0.06, green: 0.07, blue: 0.11, alpha: 1), width: 2)
}

// Sound Effects 2x4 Grid
y -= 34
drawText("Sound Effects", at: CGPoint(x: innerX, y: y), size: 13, weight: .semibold, color: NSColor(white: 0.62, alpha: 1))
let effects: [(String, Bool)] = [
    ("Bass Boost", true), ("Surround", false),
    ("Stereo Width", true), ("Loudness", false),
    ("Clarity", true), ("Compressor", false),
    ("Limiter", true), ("Crossfeed", false)
]
let colW = (innerW - 12) / 2
for (idx, item) in effects.enumerated() {
    let row = idx / 2
    let col = idx % 2
    let px = innerX + CGFloat(col) * (colW + 12)
    let py = y - 48 - CGFloat(row) * 46
    let pillRect = CGRect(x: px, y: py, width: colW, height: 38)
    let bg = item.1 ? CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.22) : CGColor(red: 1, green: 1, blue: 1, alpha: 0.06)
    fillRounded(pillRect, radius: 10, color: bg)
    if item.1 {
        strokeRounded(pillRect, radius: 10, color: CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.55), width: 1.2)
    }
    let textCol = item.1 ? NSColor(red: 0.35, green: 0.78, blue: 1.0, alpha: 1) : NSColor(white: 0.86, alpha: 1)
    drawText(item.0, at: CGPoint(x: px + 14, y: py + 10), size: 14, weight: .medium, color: textCol)
}

// 3D Spatial Audio section
y -= 234
drawText("3D Spatial Audio", at: CGPoint(x: innerX, y: y), size: 13, weight: .semibold, color: NSColor(white: 0.62, alpha: 1))
fillRounded(CGRect(x: innerX + innerW - 42, y: y - 3, width: 42, height: 22), radius: 11, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 1))
fillRounded(CGRect(x: innerX + innerW - 22, y: y - 1, width: 18, height: 18), radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))

y -= 48
fillRounded(CGRect(x: innerX, y: y, width: innerW - 84, height: 38), radius: 10, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.07))
drawText("Concert Hall", at: CGPoint(x: innerX + 14, y: y + 10), size: 14, weight: .medium, color: .white)
fillRounded(CGRect(x: innerX + innerW - 74, y: y, width: 74, height: 38), radius: 10, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.22))
strokeRounded(CGRect(x: innerX + innerW - 74, y: y, width: 74, height: 38), radius: 10, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.65), width: 1.2)
drawText("3D", at: CGPoint(x: innerX + innerW - 48, y: y + 10), size: 14, weight: .semibold, color: NSColor(red: 0.35, green: 0.92, blue: 0.86, alpha: 1))

// Mix slider
y -= 34
drawText("Mix", at: CGPoint(x: innerX, y: y + 2), size: 12, weight: .medium, color: NSColor(white: 0.6, alpha: 1))
let mixX = innerX + 38
let mixW = innerW - 86
fillRounded(CGRect(x: mixX, y: y + 7, width: mixW, height: 5), radius: 2.5, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.12))
fillRounded(CGRect(x: mixX, y: y + 7, width: mixW * 0.34, height: 5), radius: 2.5, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 1))
fillRounded(CGRect(x: mixX + mixW * 0.34 - 7, y: y + 2, width: 14, height: 14), radius: 7, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
drawText("34%", at: CGPoint(x: innerX + innerW - 36, y: y + 2), size: 12, weight: .medium, color: NSColor(white: 0.6, alpha: 1))

// Divider + Footer
y -= 24
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.10))
ctx.fill(CGRect(x: innerX, y: y, width: innerW, height: 1))

y -= 34
drawText("Open Full Window", at: CGPoint(x: innerX, y: y), size: 14, weight: .medium, color: NSColor(red: 0.28, green: 0.66, blue: 1.0, alpha: 1))
drawText("About", at: CGPoint(x: innerX + innerW - 102, y: y), size: 14, weight: .medium, color: NSColor(white: 0.62, alpha: 1))
drawText("Quit", at: CGPoint(x: innerX + innerW - 38, y: y), size: 14, weight: .medium, color: NSColor(white: 0.62, alpha: 1))

NSGraphicsContext.restoreGraphicsState()

let png = rep.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: "Resources/menu-preview.png"))
try FileManager.default.createDirectory(atPath: "website/public", withIntermediateDirectories: true)
try png.write(to: URL(fileURLWithPath: "website/public/menu-preview.png"))
print("Rendered Resources/menu-preview.png and website/public/menu-preview.png")
