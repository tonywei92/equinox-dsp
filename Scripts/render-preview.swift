import Foundation
import AppKit

// Renders a Retina-quality dual-window macOS showcase PNG for Equinox v1.0.2
// (Main Equalizer Studio Window + Floating Menu Bar Control Popover).
// Outputs: Resources/menu-preview.png and website/public/menu-preview.png

let W: CGFloat = 1600
let H: CGFloat = 1000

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

ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)

// MARK: - Drawing Primitives

func fillRounded(_ r: CGRect, radius: CGFloat, color: CGColor) {
    let p = CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setFillColor(color)
    ctx.addPath(p)
    ctx.fillPath()
}

func strokeRounded(_ r: CGRect, radius: CGFloat, color: CGColor, width: CGFloat = 1.2) {
    let p = CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setStrokeColor(color)
    ctx.setLineWidth(width)
    ctx.addPath(p)
    ctx.strokePath()
}

func drawText(
    _ str: String,
    at pt: CGPoint,
    size: CGFloat,
    weight: NSFont.Weight = .regular,
    color: NSColor = .white,
    monospacedDigits: Bool = false
) {
    let font = monospacedDigits
        ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
        : NSFont.systemFont(ofSize: size, weight: weight)
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color
    ]
    (str as NSString).draw(at: pt, withAttributes: attrs)
}

func drawTextCentered(
    _ str: String,
    in rect: CGRect,
    size: CGFloat,
    weight: NSFont.Weight = .regular,
    color: NSColor = .white,
    monospacedDigits: Bool = false
) {
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let font = monospacedDigits
        ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
        : NSFont.systemFont(ofSize: size, weight: weight)
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: para
    ]
    let attrStr = NSAttributedString(string: str, attributes: attrs)
    let bounds = attrStr.boundingRect(
        with: CGSize(width: rect.width, height: .greatestFiniteMagnitude),
        options: [.usesLineFragmentOrigin, .usesFontLeading]
    )
    let drawRect = CGRect(
        x: rect.minX,
        y: rect.midY - bounds.height / 2,
        width: rect.width,
        height: ceil(bounds.height) + 2
    )
    attrStr.draw(in: drawRect)
}

func drawTextRight(
    _ str: String,
    in rect: CGRect,
    size: CGFloat,
    weight: NSFont.Weight = .regular,
    color: NSColor = .white,
    monospacedDigits: Bool = false
) {
    let para = NSMutableParagraphStyle()
    para.alignment = .right
    let font = monospacedDigits
        ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
        : NSFont.systemFont(ofSize: size, weight: weight)
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: para
    ]
    let attrStr = NSAttributedString(string: str, attributes: attrs)
    let bounds = attrStr.boundingRect(
        with: CGSize(width: rect.width, height: .greatestFiniteMagnitude),
        options: [.usesLineFragmentOrigin, .usesFontLeading]
    )
    let drawRect = CGRect(
        x: rect.minX,
        y: rect.midY - bounds.height / 2,
        width: rect.width,
        height: ceil(bounds.height) + 2
    )
    attrStr.draw(in: drawRect)
}

func drawSymbol(
    _ name: String,
    in rect: CGRect,
    color: NSColor,
    pointSize: CGFloat,
    weight: NSFont.Weight = .medium
) {
    let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
    guard let sym = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
        .withSymbolConfiguration(config) else { return }
    let tinted = NSImage(size: sym.size)
    tinted.lockFocus()
    color.set()
    let imgRect = CGRect(origin: .zero, size: sym.size)
    sym.draw(in: imgRect)
    imgRect.fill(using: .sourceAtop)
    tinted.unlockFocus()

    let aspect = sym.size.width / max(sym.size.height, 1)
    var drawW = rect.width
    var drawH = drawW / aspect
    if drawH > rect.height {
        drawH = rect.height
        drawW = drawH * aspect
    }
    let drawRect = CGRect(
        x: rect.midX - drawW / 2,
        y: rect.midY - drawH / 2,
        width: drawW,
        height: drawH
    )
    tinted.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
}

func drawToggle(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, color: CGColor) {
    fillRounded(CGRect(x: x, y: y, width: width, height: height), radius: height / 2, color: color)
    let knob = height - 4
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -1), blur: 3, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.35))
    fillRounded(CGRect(x: x + width - knob - 2, y: y + 2, width: knob, height: knob), radius: knob / 2, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.restoreGState()
}

// MARK: - Palette

let macBlue = CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 1.0)
let eqCyan = CGColor(red: 0.22, green: 0.78, blue: 0.98, alpha: 1.0)
let spatialTeal = CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 1.0)
let brandOrange = CGColor(red: 1.0, green: 0.353, blue: 0.122, alpha: 1.0)
let liveGreen = CGColor(red: 0.20, green: 0.84, blue: 0.45, alpha: 1.0)

// ============================================================
// 1. Acoustic Obsidian Studio Background
// ============================================================
let bgGrad = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.025, green: 0.032, blue: 0.065, alpha: 1),
    CGColor(red: 0.055, green: 0.072, blue: 0.145, alpha: 1),
    CGColor(red: 0.020, green: 0.025, blue: 0.052, alpha: 1)
] as CFArray, locations: [0, 0.5, 1])!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])

// Calibrated studio ambient glows (warm amber left, cyan zenith, spatial teal right)
let glowAmber = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.24),
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glowAmber, startCenter: CGPoint(x: 310, y: 360), startRadius: 20, endCenter: CGPoint(x: 310, y: 360), endRadius: 520, options: [])

let glowTeal = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.22),
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glowTeal, startCenter: CGPoint(x: 1290, y: 310), startRadius: 20, endCenter: CGPoint(x: 1290, y: 310), endRadius: 500, options: [])

let glowBlue = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.14, green: 0.52, blue: 1.0, alpha: 0.18),
    CGColor(red: 0.14, green: 0.52, blue: 1.0, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glowBlue, startCenter: CGPoint(x: 840, y: 820), startRadius: 10, endCenter: CGPoint(x: 840, y: 820), endRadius: 480, options: [])

// Subtle architectural acoustic field arcs & fine calibration lines
ctx.saveGState()
let arcCenter = CGPoint(x: 800, y: 490)
for radius in stride(from: CGFloat(180), through: CGFloat(860), by: 85) {
    let alpha = max(0.015, 0.048 - (radius / 860.0) * 0.032)
    ctx.setStrokeColor(CGColor(red: 0.65, green: 0.82, blue: 1.0, alpha: alpha))
    ctx.setLineWidth(1.0)
    ctx.addEllipse(in: CGRect(x: arcCenter.x - radius, y: arcCenter.y - radius, width: radius * 2, height: radius * 2))
    ctx.strokePath()
}
// Delicate horizontal studio reference lines
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.025))
ctx.setLineWidth(1)
for gy in stride(from: CGFloat(120), through: CGFloat(880), by: 190) {
    ctx.move(to: CGPoint(x: 0, y: gy))
    ctx.addLine(to: CGPoint(x: W, y: gy))
}
ctx.strokePath()
ctx.restoreGState()

// ============================================================
// 2. Authentic macOS Top Menu Bar
// ============================================================
let menuBarH: CGFloat = 42
let menuBarY = H - menuBarH
fillRounded(CGRect(x: 0, y: menuBarY, width: W, height: menuBarH), radius: 0, color: CGColor(red: 0.06, green: 0.075, blue: 0.125, alpha: 0.88))
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.09))
ctx.fill(CGRect(x: 0, y: menuBarY - 1, width: W, height: 1))

// Left menu items
drawSymbol("apple.logo", in: CGRect(x: 20, y: menuBarY + 11, width: 18, height: 20), color: NSColor(white: 0.94, alpha: 1), pointSize: 16, weight: .medium)
drawText("Equinox", at: CGPoint(x: 52, y: menuBarY + 12), size: 14.5, weight: .bold, color: .white)
var mx: CGFloat = 138
for item in ["File", "Edit", "Presets", "Spatial", "Window", "Help"] {
    drawText(item, at: CGPoint(x: mx, y: menuBarY + 12), size: 14, weight: .regular, color: NSColor(white: 0.78, alpha: 1))
    mx += CGFloat(item.count) * 8.4 + 26
}

// Active Equinox Menu Bar Icon Pill (anchored directly above right-side Popover)
let popX: CGFloat = 1046
let popW: CGFloat = 490
let popCenterX = popX + popW / 2 // 1291

let eqPillRect = CGRect(x: popCenterX - 24, y: menuBarY + 5, width: 48, height: 32)
fillRounded(eqPillRect, radius: 7, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.18))
strokeRounded(eqPillRect, radius: 7, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.12), width: 1)
for (idx, hOff) in [9.0, 17.0, 12.0].enumerated() {
    let bx = popCenterX - 10 + CGFloat(idx) * 8.5
    fillRounded(CGRect(x: bx, y: menuBarY + 12, width: 2.8, height: 18), radius: 1.4, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.88))
    fillRounded(CGRect(x: bx - 1.6, y: menuBarY + 12 + CGFloat(hOff) - 4, width: 6.0, height: 4.5), radius: 2, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
}

// Right macOS status icons & clock
drawSymbol("wifi", in: CGRect(x: 1344, y: menuBarY + 12, width: 19, height: 18), color: NSColor(white: 0.86, alpha: 1), pointSize: 14)
drawSymbol("battery.100", in: CGRect(x: 1380, y: menuBarY + 12, width: 24, height: 18), color: NSColor(white: 0.86, alpha: 1), pointSize: 15)
drawSymbol("switch.2", in: CGRect(x: 1420, y: menuBarY + 12, width: 18, height: 18), color: NSColor(white: 0.86, alpha: 1), pointSize: 14)
drawText("Thu 9:41 AM", at: CGPoint(x: 1456, y: menuBarY + 12), size: 14, weight: .medium, color: NSColor(white: 0.90, alpha: 1))

// Shared EQ Data (Electronic preset curve)
let bandLabels = ["31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
let gains: [CGFloat] = [5.0, 4.5, 2.0, -1.0, -1.5, 0.5, 1.5, 3.0, 4.0, 4.5]
let specLevels: [CGFloat] = [0.74, 0.82, 0.66, 0.48, 0.40, 0.54, 0.68, 0.76, 0.62, 0.46]

// Helper: Draw EQ Curve + Live 60fps GPU Spectrum inside any rect
func drawEQCurveWell(in eqRect: CGRect, compact: Bool) {
    // Recessed acoustic well
    let wellGrad = CGGradient(colorsSpace: cs, colors: [
        CGColor(red: 0.05, green: 0.065, blue: 0.105, alpha: 1),
        CGColor(red: 0.035, green: 0.045, blue: 0.080, alpha: 1)
    ] as CFArray, locations: [0, 1])!
    ctx.saveGState()
    let wellPath = CGPath(roundedRect: eqRect, cornerWidth: compact ? 12 : 14, cornerHeight: compact ? 12 : 14, transform: nil)
    ctx.addPath(wellPath)
    ctx.clip()
    ctx.drawLinearGradient(wellGrad, start: CGPoint(x: eqRect.minX, y: eqRect.maxY), end: CGPoint(x: eqRect.minX, y: eqRect.minY), options: [])

    let leftPad: CGFloat = compact ? 14 : 44
    let rightPad: CGFloat = compact ? 14 : 20
    let plotRect = CGRect(
        x: eqRect.minX + leftPad,
        y: eqRect.minY + (compact ? 10 : 18),
        width: eqRect.width - leftPad - rightPad,
        height: eqRect.height - (compact ? 20 : 36)
    )

    // Horizontal dB grid lines (-12, -6, 0, +6, +12)
    let dbStops: [(CGFloat, String)] = [(0.10, "-12"), (0.30, "-6"), (0.50, "0 dB"), (0.70, "+6"), (0.90, "+12")]
    for (frac, label) in dbStops {
        let gy = plotRect.minY + plotRect.height * frac
        let isZero = abs(frac - 0.5) < 0.01
        ctx.saveGState()
        ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: isZero ? 0.22 : 0.08))
        ctx.setLineWidth(isZero ? 1.0 : 0.8)
        if !isZero {
            ctx.setLineDash(phase: 0, lengths: [3, 4])
        }
        ctx.move(to: CGPoint(x: plotRect.minX, y: gy))
        ctx.addLine(to: CGPoint(x: plotRect.maxX, y: gy))
        ctx.strokePath()
        ctx.restoreGState()

        if !compact {
            drawTextRight(
                label,
                in: CGRect(x: eqRect.minX + 4, y: gy - 8, width: 34, height: 16),
                size: 10.5,
                weight: isZero ? .semibold : .regular,
                color: NSColor(white: isZero ? 0.62 : 0.42, alpha: 1),
                monospacedDigits: true
            )
        }
    }

    // 60fps GPU Spectrum Bars (10 primary CALayer-style glowing bars with vertical gradient)
    let barGrad = CGGradient(colorsSpace: cs, colors: [
        CGColor(red: 0.22, green: 0.82, blue: 0.98, alpha: 0.42),
        CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.20),
        CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.03)
    ] as CFArray, locations: [0, 0.55, 1])!

    var pts: [CGPoint] = []
    let barW: CGFloat = compact ? 18 : 28
    for i in 0..<10 {
        let t = CGFloat(i) / 9.0
        let bx = plotRect.minX + 16 + t * (plotRect.width - 32)
        let sh = specLevels[i] * (plotRect.height * 0.88)
        let barRect = CGRect(x: bx - barW / 2, y: eqRect.minY + 4, width: barW, height: sh)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: barRect, cornerWidth: compact ? 4 : 5, cornerHeight: compact ? 4 : 5, transform: nil))
        ctx.clip()
        ctx.drawLinearGradient(barGrad, start: CGPoint(x: bx, y: barRect.maxY), end: CGPoint(x: bx, y: barRect.minY), options: [])
        ctx.restoreGState()

        // Crisp peak cap highlight on each spectrum bar
        fillRounded(CGRect(x: bx - barW / 2, y: barRect.maxY - 2.5, width: barW, height: 2.5), radius: 1.2, color: CGColor(red: 0.45, green: 0.88, blue: 1.0, alpha: 0.55))

        let ny = plotRect.midY + (gains[i] / 12.0) * (plotRect.height * 0.40)
        pts.append(CGPoint(x: bx, y: ny))
    }

    // Smooth cubic spline path
    let curve = CGMutablePath()
    curve.move(to: pts[0])
    for i in 1..<pts.count {
        let prev = pts[i - 1]
        let curr = pts[i]
        let midX = (prev.x + curr.x) * 0.5
        curve.addCurve(to: curr, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: curr.y))
    }

    // Translucent luminous area fill under the EQ curve toward 0 dB axis
    let fillPath = curve.mutableCopy()!
    fillPath.addLine(to: CGPoint(x: pts.last!.x, y: plotRect.midY))
    fillPath.addLine(to: CGPoint(x: pts.first!.x, y: plotRect.midY))
    fillPath.closeSubpath()

    let areaGrad = CGGradient(colorsSpace: cs, colors: [
        CGColor(red: 0.22, green: 0.80, blue: 0.98, alpha: 0.26),
        CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.04)
    ] as CFArray, locations: [0, 1])!
    ctx.saveGState()
    ctx.addPath(fillPath)
    ctx.clip()
    ctx.drawLinearGradient(areaGrad, start: CGPoint(x: eqRect.midX, y: plotRect.maxY), end: CGPoint(x: eqRect.midX, y: plotRect.minY), options: [])
    ctx.restoreGState()

    // Glowing EQ spline stroke
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 10, color: CGColor(red: 0.22, green: 0.78, blue: 0.98, alpha: 0.65))
    ctx.setStrokeColor(eqCyan)
    ctx.setLineWidth(compact ? 2.8 : 3.2)
    ctx.setLineCap(.round)
    ctx.addPath(curve)
    ctx.strokePath()
    ctx.restoreGState()

    // Band control nodes
    let nodeR: CGFloat = compact ? 5.2 : 6.2
    for pt in pts {
        fillRounded(CGRect(x: pt.x - nodeR, y: pt.y - nodeR, width: nodeR * 2, height: nodeR * 2), radius: nodeR, color: eqCyan)
        strokeRounded(CGRect(x: pt.x - nodeR, y: pt.y - nodeR, width: nodeR * 2, height: nodeR * 2), radius: nodeR, color: CGColor(red: 0.04, green: 0.055, blue: 0.09, alpha: 1), width: 2.0)
        fillRounded(CGRect(x: pt.x - 2, y: pt.y - 2, width: 4, height: 4), radius: 2, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.9))
    }

    ctx.restoreGState() // end well clip
    strokeRounded(eqRect, radius: compact ? 12 : 14, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.11), width: 1)
}

// ============================================================
// 3. LEFT WINDOW: Equinox Full Equalizer Window (macOS Dark Mode)
// ============================================================
let winX: CGFloat = 64
let winY: CGFloat = 122
let winW: CGFloat = 948
let winH: CGFloat = 770
let sideW: CGFloat = 216

// Deep realistic macOS window shadow
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -26), blur: 68, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.74))
fillRounded(CGRect(x: winX, y: winY, width: winW, height: winH), radius: 18, color: CGColor(red: 0.105, green: 0.112, blue: 0.145, alpha: 0.98))
ctx.restoreGState()

// Clip window interiors
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: CGRect(x: winX, y: winY, width: winW, height: winH), cornerWidth: 18, cornerHeight: 18, transform: nil))
ctx.clip()

// Sidebar surface
ctx.setFillColor(CGColor(red: 0.132, green: 0.140, blue: 0.178, alpha: 1))
ctx.fill(CGRect(x: winX, y: winY, width: sideW, height: winH))
ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.45))
ctx.fill(CGRect(x: winX + sideW, y: winY, width: 1, height: winH))

// Traffic lights
let tlY = winY + winH - 28
let tlCols: [CGColor] = [
    CGColor(red: 1.0, green: 0.37, blue: 0.34, alpha: 1),
    CGColor(red: 1.0, green: 0.74, blue: 0.18, alpha: 1),
    CGColor(red: 0.15, green: 0.79, blue: 0.25, alpha: 1)
]
for (idx, col) in tlCols.enumerated() {
    fillRounded(CGRect(x: winX + 18 + CGFloat(idx) * 20, y: tlY, width: 12, height: 12), radius: 6, color: col)
}

// App Identity inside Sidebar
let rootDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconRect = CGRect(x: winX + 18, y: winY + winH - 86, width: 32, height: 32)
if let appIcon = NSImage(contentsOf: rootDir.appendingPathComponent("Resources/AppIcon.png")) {
    appIcon.draw(in: iconRect)
} else {
    fillRounded(iconRect, radius: 8, color: macBlue)
}
drawText("Equinox", at: CGPoint(x: iconRect.maxX + 10, y: iconRect.minY + 11), size: 15, weight: .bold, color: .white)
drawText("v1.0.2", at: CGPoint(x: iconRect.maxX + 10, y: iconRect.minY - 3), size: 11.5, weight: .medium, color: NSColor(white: 0.56, alpha: 1), monospacedDigits: true)

// Sidebar Navigation Tabs (matches MainWindowView.swift MainTab)
struct NavTab {
    let title: String
    let icon: String
    let tint: CGColor
    let selected: Bool
}

let tabs: [NavTab] = [
    NavTab(title: "Equalizer", icon: "slider.vertical.3", tint: macBlue, selected: true),
    NavTab(title: "Sound Effects", icon: "sparkles", tint: CGColor(red: 0.68, green: 0.35, blue: 0.96, alpha: 1), selected: false),
    NavTab(title: "3D Spatial", icon: "cube.transparent.fill", tint: CGColor(red: 0.16, green: 0.76, blue: 0.92, alpha: 1), selected: false),
    NavTab(title: "Presets", icon: "list.bullet.rectangle.portrait", tint: brandOrange, selected: false),
    NavTab(title: "Settings", icon: "gearshape.fill", tint: CGColor(red: 0.50, green: 0.52, blue: 0.58, alpha: 1), selected: false),
    NavTab(title: "About", icon: "info.circle.fill", tint: spatialTeal, selected: false),
]

var tabY = winY + winH - 148
for tab in tabs {
    let row = CGRect(x: winX + 12, y: tabY, width: sideW - 24, height: 38)
    if tab.selected {
        fillRounded(row, radius: 9, color: CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.90))
    }
    let tile = CGRect(x: row.minX + 8, y: row.minY + 7, width: 24, height: 24)
    fillRounded(tile, radius: 6, color: tab.selected ? CGColor(red: 1, green: 1, blue: 1, alpha: 0.24) : tab.tint)
    drawSymbol(tab.icon, in: tile.insetBy(dx: 4, dy: 4), color: .white, pointSize: 12.5, weight: .semibold)
    drawText(tab.title, at: CGPoint(x: tile.maxX + 11, y: row.minY + 10), size: 14, weight: tab.selected ? .semibold : .regular, color: tab.selected ? .white : NSColor(white: 0.85, alpha: 1))
    tabY -= 44
}

// Sidebar bottom audio engine status card
let statusCard = CGRect(x: winX + 14, y: winY + 18, width: sideW - 28, height: 74)
fillRounded(statusCard, radius: 11, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.045))
strokeRounded(statusCard, radius: 11, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08), width: 1)
fillRounded(CGRect(x: statusCard.minX + 12, y: statusCard.maxY - 22, width: 8, height: 8), radius: 4, color: liveGreen)
drawText("Engine Active", at: CGPoint(x: statusCard.minX + 26, y: statusCard.maxY - 26), size: 12.5, weight: .semibold, color: .white)
drawText("48 kHz · 60fps GPU", at: CGPoint(x: statusCard.minX + 12, y: statusCard.minY + 26), size: 11.5, weight: .regular, color: NSColor(white: 0.62, alpha: 1), monospacedDigits: true)
drawText("CPU Load: 3.1%", at: CGPoint(x: statusCard.minX + 12, y: statusCard.minY + 9), size: 11.5, weight: .medium, color: NSColor(red: 0.35, green: 0.90, blue: 0.78, alpha: 1), monospacedDigits: true)

// ============================================================
// Main Window Detail Pane (Equalizer Tab)
// ============================================================
let detailX = winX + sideW + 1
let detailW = winW - sideW - 1
let pad: CGFloat = 28
let cX = detailX + pad
let cW = detailW - pad * 2 // 675

// Toolbar header
let barY = winY + winH - 58
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.06))
ctx.fill(CGRect(x: detailX, y: barY, width: detailW, height: 1))

drawText("Equalizer", at: CGPoint(x: cX, y: barY + 17), size: 19, weight: .bold, color: .white)

// Toolbar right: Active preset pill + Master toggle
let presetPill = CGRect(x: cX + cW - 228, y: barY + 13, width: 158, height: 30)
fillRounded(presetPill, radius: 8, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
strokeRounded(presetPill, radius: 8, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.10), width: 1)
drawSymbol("slider.horizontal.3", in: CGRect(x: presetPill.minX + 10, y: presetPill.minY + 8, width: 14, height: 14), color: NSColor(white: 0.65, alpha: 1), pointSize: 12)
drawText("Electronic", at: CGPoint(x: presetPill.minX + 30, y: presetPill.minY + 7), size: 13, weight: .semibold, color: .white)
drawSymbol("chevron.up.chevron.down", in: CGRect(x: presetPill.maxX - 22, y: presetPill.minY + 8, width: 12, height: 14), color: NSColor(white: 0.55, alpha: 1), pointSize: 10.5)

drawToggle(x: cX + cW - 52, y: barY + 14, width: 52, height: 28, color: macBlue)

// Hero EQ Frequency Response + Live Spectrum Box
let mainEQRect = CGRect(x: cX, y: barY - 268, width: cW, height: 244)
drawEQCurveWell(in: mainEQRect, compact: false)

// 10-Band Precision Fader Console Card
let faderCardRect = CGRect(x: cX, y: mainEQRect.minY - 306, width: cW, height: 288)
fillRounded(faderCardRect, radius: 14, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.035))
strokeRounded(faderCardRect, radius: 14, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08), width: 1)

// Subtle 0 dB reference line behind all 10 faders
let trackBot = faderCardRect.minY + 46
let trackH: CGFloat = 190
let zeroY = trackBot + trackH / 2
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.09))
ctx.fill(CGRect(x: faderCardRect.minX + 20, y: zeroY, width: faderCardRect.width - 40, height: 1))

let colStep = (faderCardRect.width - 56) / 9.0
for i in 0..<10 {
    let fx = faderCardRect.minX + 28 + CGFloat(i) * colStep
    let g = gains[i]
    let gStr = g >= 0 ? String(format: "+%.1f", g) : String(format: "%.1f", g)

    // dB readout above track
    drawTextCentered(
        gStr,
        in: CGRect(x: fx - 26, y: faderCardRect.maxY - 32, width: 52, height: 18),
        size: 11.5,
        weight: .semibold,
        color: g >= 0 ? NSColor(red: 0.42, green: 0.84, blue: 1.0, alpha: 1) : NSColor(white: 0.64, alpha: 1),
        monospacedDigits: true
    )

    // Recessed track slot
    let trackRect = CGRect(x: fx - 4, y: trackBot, width: 8, height: trackH)
    fillRounded(trackRect, radius: 4, color: CGColor(red: 0.04, green: 0.05, blue: 0.08, alpha: 1))
    strokeRounded(trackRect, radius: 4, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.07), width: 0.8)

    // Active fill from 0 dB center to knob
    let norm = g / 12.0
    let knobY = zeroY + norm * (trackH * 0.45)
    let fillMinY = min(zeroY, knobY)
    let fillH = abs(knobY - zeroY)
    if fillH > 1 {
        let fillColor = g >= 0
            ? CGColor(red: 0.14, green: 0.66, blue: 1.0, alpha: 0.92)
            : CGColor(red: 0.46, green: 0.56, blue: 0.85, alpha: 0.72)
        fillRounded(CGRect(x: fx - 3.5, y: fillMinY, width: 7, height: fillH), radius: 3.5, color: fillColor)
    }

    // Tactile glowing fader knob
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.55))
    fillRounded(CGRect(x: fx - 9.5, y: knobY - 9.5, width: 19, height: 19), radius: 9.5, color: CGColor(red: 0.96, green: 0.97, blue: 1.0, alpha: 1))
    ctx.restoreGState()
    fillRounded(CGRect(x: fx - 3.5, y: knobY - 3.5, width: 7, height: 7), radius: 3.5, color: g >= 0 ? macBlue : CGColor(red: 0.45, green: 0.50, blue: 0.62, alpha: 1))

    // Frequency label below track
    drawTextCentered(
        bandLabels[i],
        in: CGRect(x: fx - 24, y: faderCardRect.minY + 14, width: 48, height: 18),
        size: 12,
        weight: .medium,
        color: NSColor(white: 0.62, alpha: 1),
        monospacedDigits: true
    )
}

// Bottom Preamp + Stereo Output Meter Card
let meterCardRect = CGRect(x: cX, y: winY + 20, width: cW, height: 64)
fillRounded(meterCardRect, radius: 12, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.035))
strokeRounded(meterCardRect, radius: 12, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08), width: 1)

// Preamp control (left half)
drawText("Preamp", at: CGPoint(x: meterCardRect.minX + 18, y: meterCardRect.midY - 8), size: 13, weight: .semibold, color: NSColor(white: 0.76, alpha: 1))
let preX = meterCardRect.minX + 80
let preW: CGFloat = 176
fillRounded(CGRect(x: preX, y: meterCardRect.midY - 3, width: preW, height: 6), radius: 3, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.12))
fillRounded(CGRect(x: preX, y: meterCardRect.midY - 3, width: preW * 0.44, height: 6), radius: 3, color: macBlue)
fillRounded(CGRect(x: preX + preW * 0.44 - 8, y: meterCardRect.midY - 8, width: 16, height: 16), radius: 8, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
drawText("-1.5 dB", at: CGPoint(x: preX + preW + 14, y: meterCardRect.midY - 8), size: 12.5, weight: .medium, color: NSColor(white: 0.68, alpha: 1), monospacedDigits: true)

// Vertical separator
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
ctx.fill(CGRect(x: meterCardRect.midX + 16, y: meterCardRect.minY + 14, width: 1, height: 36))

// Output Stereo Meter (right half)
let outX = meterCardRect.midX + 34
drawText("L", at: CGPoint(x: outX, y: meterCardRect.midY + 3), size: 10.5, weight: .bold, color: NSColor(white: 0.56, alpha: 1))
drawText("R", at: CGPoint(x: outX, y: meterCardRect.midY - 13), size: 10.5, weight: .bold, color: NSColor(white: 0.56, alpha: 1))

let segCount = 24
let segStartX = outX + 18
for ch in 0..<2 {
    let segY = ch == 0 ? meterCardRect.midY + 5 : meterCardRect.midY - 11
    let activeCount = ch == 0 ? 19 : 18
    for s in 0..<segCount {
        let sx = segStartX + CGFloat(s) * 8.0
        let active = s < activeCount
        let col: CGColor
        if !active {
            col = CGColor(red: 1, green: 1, blue: 1, alpha: 0.08)
        } else if s < 16 {
            col = CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.92)
        } else if s < 20 {
            col = CGColor(red: 0.98, green: 0.76, blue: 0.22, alpha: 0.95)
        } else {
            col = brandOrange
        }
        fillRounded(CGRect(x: sx, y: segY, width: 5.5, height: 8), radius: 2, color: col)
    }
}
// Limiter badge
let limBadge = CGRect(x: meterCardRect.maxX - 80, y: meterCardRect.midY - 12, width: 64, height: 24)
fillRounded(limBadge, radius: 6, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.16))
strokeRounded(limBadge, radius: 6, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.45), width: 1)
drawTextCentered("LIMIT", in: limBadge, size: 10.5, weight: .bold, color: NSColor(red: 0.36, green: 0.92, blue: 0.86, alpha: 1))

ctx.restoreGState() // end main window clip
strokeRounded(CGRect(x: winX, y: winY, width: winW, height: winH), radius: 18, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.15), width: 1.2)

// ============================================================
// 4. RIGHT HERO: Floating macOS Menu Bar Popover (v1.0.2)
// ============================================================
let popH: CGFloat = 758
let popY: CGFloat = 186

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -28), blur: 72, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.80))
fillRounded(CGRect(x: popX, y: popY, width: popW, height: popH), radius: 22, color: CGColor(red: 0.112, green: 0.120, blue: 0.158, alpha: 0.97))
ctx.restoreGState()
strokeRounded(CGRect(x: popX, y: popY, width: popW, height: popH), radius: 22, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.16), width: 1.3)

// Popover caret triangle anchored right up to the Equinox menu bar icon
let tri = CGMutablePath()
tri.move(to: CGPoint(x: popCenterX - 13, y: popY + popH - 1))
tri.addLine(to: CGPoint(x: popCenterX, y: popY + popH + 12))
tri.addLine(to: CGPoint(x: popCenterX + 13, y: popY + popH - 1))
tri.closeSubpath()
ctx.setFillColor(CGColor(red: 0.112, green: 0.120, blue: 0.158, alpha: 0.97))
ctx.addPath(tri)
ctx.fillPath()

let pPad: CGFloat = 24
let px = popX + pPad
let pw = popW - pPad * 2 // 442
var y = popY + popH - 46

// Popover Header: green status dot + Equinox + v1.0.2 + Master toggle
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 8, color: CGColor(red: 0.20, green: 0.84, blue: 0.45, alpha: 0.7))
fillRounded(CGRect(x: px, y: y + 7, width: 11, height: 11), radius: 5.5, color: liveGreen)
ctx.restoreGState()
drawText("Equinox", at: CGPoint(x: px + 20, y: y), size: 21, weight: .bold, color: .white)

let verPill = CGRect(x: px + 112, y: y + 3, width: 58, height: 22)
fillRounded(verPill, radius: 11, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
drawTextCentered("v1.0.2", in: verPill, size: 12.5, weight: .medium, color: NSColor(white: 0.72, alpha: 1), monospacedDigits: true)

drawToggle(x: px + pw - 50, y: y + 1, width: 50, height: 26, color: macBlue)

// Output status subtitle
y -= 28
drawText("Active on MacBook Pro Speakers (48000 Hz)", at: CGPoint(x: px, y: y), size: 13.5, weight: .regular, color: NSColor(white: 0.60, alpha: 1))

// Volume slider with speaker SF Symbol
y -= 36
drawSymbol("speaker.wave.2.fill", in: CGRect(x: px, y: y + 2, width: 18, height: 16), color: NSColor(white: 0.65, alpha: 1), pointSize: 13)
let volX = px + 28
let volW = pw - 74
fillRounded(CGRect(x: volX, y: y + 7, width: volW, height: 6), radius: 3, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.12))
fillRounded(CGRect(x: volX, y: y + 7, width: volW * 0.76, height: 6), radius: 3, color: macBlue)
fillRounded(CGRect(x: volX + volW * 0.76 - 8.5, y: y + 1.5, width: 17, height: 17), radius: 8.5, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
drawTextRight("76%", in: CGRect(x: px + pw - 40, y: y + 1, width: 40, height: 18), size: 13, weight: .medium, color: NSColor(white: 0.66, alpha: 1), monospacedDigits: true)

// Preset picker row (with real SF Symbols)
y -= 48
let pDropRect = CGRect(x: px, y: y, width: pw - 88, height: 36)
fillRounded(pDropRect, radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.075))
strokeRounded(pDropRect, radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08), width: 1)
drawSymbol("slider.horizontal.3", in: CGRect(x: pDropRect.minX + 12, y: pDropRect.minY + 10, width: 16, height: 16), color: NSColor(white: 0.62, alpha: 1), pointSize: 13)
drawText("Electronic", at: CGPoint(x: pDropRect.minX + 36, y: pDropRect.minY + 9), size: 14.5, weight: .semibold, color: .white)
drawSymbol("chevron.up.chevron.down", in: CGRect(x: pDropRect.maxX - 24, y: pDropRect.minY + 10, width: 13, height: 16), color: NSColor(white: 0.56, alpha: 1), pointSize: 11)

let plusRect = CGRect(x: px + pw - 80, y: y, width: 36, height: 36)
fillRounded(plusRect, radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
drawSymbol("plus", in: plusRect.insetBy(dx: 10, dy: 10), color: .white, pointSize: 13.5, weight: .semibold)

let resetRect = CGRect(x: px + pw - 36, y: y, width: 36, height: 36)
fillRounded(resetRect, radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
drawSymbol("arrow.counterclockwise", in: resetRect.insetBy(dx: 10, dy: 10), color: .white, pointSize: 13, weight: .semibold)

// Compact EQ Curve + Live Spectrum card
y -= 174
drawEQCurveWell(in: CGRect(x: px, y: y, width: pw, height: 158), compact: true)

// Sound Effects 2x4 Grid WITH real SF Symbols (matching MenuBarPopoverView.swift)
y -= 30
drawText("Sound Effects", at: CGPoint(x: px, y: y), size: 12.5, weight: .semibold, color: NSColor(white: 0.62, alpha: 1))

let effects: [(String, String, Bool)] = [
    ("Bass Boost", "waveform.path.ecg", true),
    ("Surround", "dot.radiowaves.left.and.right", false),
    ("Stereo Width", "arrow.left.and.right", true),
    ("Loudness", "speaker.wave.3", false),
    ("Clarity", "sparkles", true),
    ("Compressor", "arrow.down.right.and.arrow.up.left", false),
    ("Limiter", "shield.lefthalf.filled", true),
    ("Crossfeed", "headphones", false)
]

let colW = (pw - 10) / 2
for (idx, item) in effects.enumerated() {
    let row = idx / 2
    let col = idx % 2
    let ex = px + CGFloat(col) * (colW + 10)
    let ey = y - 44 - CGFloat(row) * 44
    let pill = CGRect(x: ex, y: ey, width: colW, height: 36)
    let bg = item.2 ? CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.22) : CGColor(red: 1, green: 1, blue: 1, alpha: 0.055)
    fillRounded(pill, radius: 9, color: bg)
    if item.2 {
        strokeRounded(pill, radius: 9, color: CGColor(red: 0.04, green: 0.52, blue: 1.0, alpha: 0.58), width: 1.1)
    }
    let tintColor = item.2 ? NSColor(red: 0.38, green: 0.80, blue: 1.0, alpha: 1) : NSColor(white: 0.82, alpha: 1)
    drawSymbol(item.1, in: CGRect(x: ex + 12, y: ey + 10, width: 16, height: 16), color: tintColor, pointSize: 12.5, weight: .medium)
    drawText(item.0, at: CGPoint(x: ex + 36, y: ey + 9), size: 13.5, weight: .medium, color: tintColor)
}

// 3D Spatial Audio section
y -= 218
drawText("3D Spatial Audio", at: CGPoint(x: px, y: y), size: 12.5, weight: .semibold, color: NSColor(white: 0.62, alpha: 1))
drawToggle(x: px + pw - 42, y: y - 3, width: 42, height: 22, color: spatialTeal)

y -= 44
let envRect = CGRect(x: px, y: y, width: pw - 86, height: 36)
fillRounded(envRect, radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.07))
strokeRounded(envRect, radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08), width: 1)
drawSymbol("cube.transparent.fill", in: CGRect(x: envRect.minX + 11, y: envRect.minY + 10, width: 16, height: 16), color: NSColor(red: 0.35, green: 0.92, blue: 0.86, alpha: 1), pointSize: 13)
drawText("Concert Hall", at: CGPoint(x: envRect.minX + 35, y: envRect.minY + 9), size: 13.5, weight: .medium, color: .white)
drawSymbol("chevron.up.chevron.down", in: CGRect(x: envRect.maxX - 22, y: envRect.minY + 10, width: 12, height: 16), color: NSColor(white: 0.56, alpha: 1), pointSize: 11)

let d3Rect = CGRect(x: px + pw - 78, y: y, width: 78, height: 36)
fillRounded(d3Rect, radius: 9, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.22))
strokeRounded(d3Rect, radius: 9, color: CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.65), width: 1.2)
drawSymbol("headphones", in: CGRect(x: d3Rect.minX + 13, y: d3Rect.minY + 10, width: 16, height: 16), color: NSColor(red: 0.35, green: 0.92, blue: 0.86, alpha: 1), pointSize: 13)
drawText("3D", at: CGPoint(x: d3Rect.minX + 36, y: d3Rect.minY + 9), size: 13.5, weight: .bold, color: NSColor(red: 0.35, green: 0.92, blue: 0.86, alpha: 1))

// Mix slider
y -= 32
drawText("Mix", at: CGPoint(x: px, y: y + 2), size: 12, weight: .medium, color: NSColor(white: 0.60, alpha: 1))
let mixX = px + 34
let mixW = pw - 78
fillRounded(CGRect(x: mixX, y: y + 6, width: mixW, height: 5), radius: 2.5, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.12))
fillRounded(CGRect(x: mixX, y: y + 6, width: mixW * 0.34, height: 5), radius: 2.5, color: spatialTeal)
fillRounded(CGRect(x: mixX + mixW * 0.34 - 7, y: y + 1.5, width: 14, height: 14), radius: 7, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
drawTextRight("34%", in: CGRect(x: px + pw - 38, y: y + 1, width: 38, height: 16), size: 12, weight: .medium, color: NSColor(white: 0.62, alpha: 1), monospacedDigits: true)

// Divider + Footer actions
y -= 24
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.10))
ctx.fill(CGRect(x: px, y: y, width: pw, height: 1))

y -= 34
drawSymbol("macwindow", in: CGRect(x: px, y: y + 2, width: 17, height: 15), color: NSColor(red: 0.30, green: 0.68, blue: 1.0, alpha: 1), pointSize: 13.5)
drawText("Open Full Window", at: CGPoint(x: px + 23, y: y), size: 14, weight: .medium, color: NSColor(red: 0.30, green: 0.68, blue: 1.0, alpha: 1))

drawSymbol("cup.and.saucer.fill", in: CGRect(x: px + pw - 134, y: y + 2, width: 16, height: 15), color: NSColor(red: 1.0, green: 0.45, blue: 0.36, alpha: 0.90), pointSize: 12.5)
drawText("About", at: CGPoint(x: px + pw - 102, y: y), size: 14, weight: .medium, color: NSColor(white: 0.62, alpha: 1))
drawText("Quit", at: CGPoint(x: px + pw - 38, y: y), size: 14, weight: .medium, color: NSColor(white: 0.62, alpha: 1))

// ============================================================
// 5. Editorial Bottom Calibration Strip
// ============================================================
let stripW: CGFloat = 860
let stripH: CGFloat = 36
let stripRect = CGRect(x: (W - stripW) / 2, y: 34, width: stripW, height: stripH)
fillRounded(stripRect, radius: 18, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.045))
strokeRounded(stripRect, radius: 18, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.09), width: 1)

drawTextCentered(
    "10-Band Equalizer   ·   60fps GPU Spectrum   ·   8 Sound Effects   ·   20 3D Spatial Environments   ·   macOS 14.2+",
    in: stripRect,
    size: 13,
    weight: .medium,
    color: NSColor(white: 0.72, alpha: 1)
)

NSGraphicsContext.restoreGraphicsState()

let png = rep.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: "Resources/menu-preview.png"))
try FileManager.default.createDirectory(atPath: "website/public", withIntermediateDirectories: true)
try png.write(to: URL(fileURLWithPath: "website/public/menu-preview.png"))
print("Rendered Resources/menu-preview.png and website/public/menu-preview.png")
