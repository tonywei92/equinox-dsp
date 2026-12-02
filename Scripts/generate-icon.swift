import Foundation
import AppKit

// Generates a 1024x1024 macOS-style Equinox App Icon PNG
let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()

guard let ctx = NSGraphicsContext.current?.cgContext else {
    fatalError("No graphics context")
}

// 1. macOS squircle background (inset slightly for standard macOS icon grid)
let rect = CGRect(x: 64, y: 64, width: 896, height: 896)
let cornerRadius: CGFloat = 200
let bgPath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

// Deep obsidian-to-indigo radial/linear gradient
let colorSpace = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    CGColor(red: 0.06, green: 0.08, blue: 0.16, alpha: 1.0),
    CGColor(red: 0.10, green: 0.13, blue: 0.28, alpha: 1.0),
    CGColor(red: 0.04, green: 0.05, blue: 0.11, alpha: 1.0)
] as CFArray
let bgGradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.5, 1.0])!
ctx.drawLinearGradient(bgGradient, start: CGPoint(x: 512, y: 960), end: CGPoint(x: 512, y: 64), options: [])

// Subtle ambient glow behind EQ bars
let glowColors = [
    CGColor(red: 0.22, green: 0.52, blue: 1.0, alpha: 0.38),
    CGColor(red: 0.58, green: 0.25, blue: 0.98, alpha: 0.18),
    CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.0)
] as CFArray
let glowGrad = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 0.45, 1.0])!
ctx.drawRadialGradient(
    glowGrad,
    startCenter: CGPoint(x: 512, y: 512),
    startRadius: 20,
    endCenter: CGPoint(x: 512, y: 512),
    endRadius: 430,
    options: []
)

// 2. Five sleek glowing EQ sliders / bars
let barCount = 5
let barWidth: CGFloat = 68
let barSpacing: CGFloat = 56
let totalWidth = CGFloat(barCount) * barWidth + CGFloat(barCount - 1) * barSpacing
let startX = (1024 - totalWidth) / 2.0
let heights: [CGFloat] = [280, 440, 560, 390, 310]
let knobPositions: [CGFloat] = [0.38, 0.68, 0.82, 0.56, 0.45]

let trackY: CGFloat = 220
let trackH: CGFloat = 584

for i in 0..<barCount {
    let x = startX + CGFloat(i) * (barWidth + barSpacing)

    // Recessed track
    let trackRect = CGRect(x: x + (barWidth - 26) / 2, y: trackY, width: 26, height: trackH)
    let trackPath = CGPath(roundedRect: trackRect, cornerWidth: 13, cornerHeight: 13, transform: nil)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.10))
    ctx.addPath(trackPath)
    ctx.fillPath()

    // Active glowing fill bar
    let fillH = heights[i]
    let fillRect = CGRect(x: x + (barWidth - 26) / 2, y: trackY, width: 26, height: fillH)
    let fillPath = CGPath(roundedRect: fillRect, cornerWidth: 13, cornerHeight: 13, transform: nil)

    ctx.saveGState()
    ctx.addPath(fillPath)
    ctx.clip()
    let barColors = [
        CGColor(red: 0.18, green: 0.78, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.35, green: 0.45, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.68, green: 0.30, blue: 0.98, alpha: 1.0)
    ] as CFArray
    let barGrad = CGGradient(colorsSpace: colorSpace, colors: barColors, locations: [0.0, 0.5, 1.0])!
    ctx.drawLinearGradient(barGrad, start: CGPoint(x: x, y: trackY + trackH), end: CGPoint(x: x, y: trackY), options: [])
    ctx.restoreGState()

    // Slider knob
    let knobY = trackY + trackH * knobPositions[i]
    let knobRect = CGRect(x: x + 4, y: knobY - 22, width: barWidth - 8, height: 44)
    let knobPath = CGPath(roundedRect: knobRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.55))
    ctx.setFillColor(CGColor(red: 0.96, green: 0.97, blue: 1.0, alpha: 1.0))
    ctx.addPath(knobPath)
    ctx.fillPath()
    ctx.restoreGState()

    // Center indicator line on knob
    let lineRect = CGRect(x: x + 18, y: knobY - 2.5, width: barWidth - 36, height: 5)
    let linePath = CGPath(roundedRect: lineRect, cornerWidth: 2.5, cornerHeight: 2.5, transform: nil)
    ctx.setFillColor(CGColor(red: 0.22, green: 0.46, blue: 0.98, alpha: 0.85))
    ctx.addPath(linePath)
    ctx.fillPath()
}

// Crisp glass rim border
ctx.restoreGState()
ctx.addPath(bgPath)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.16))
ctx.setLineWidth(4)
ctx.strokePath()

image.unlockFocus()

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/tmp/equinox_icon_1024.png"
if let tiff = image.tiffRepresentation,
   let bitmap = NSBitmapImageRep(data: tiff),
   let png = bitmap.representation(using: .png, properties: [:]) {
    try png.write(to: URL(fileURLWithPath: outPath))
    print("Wrote icon to \(outPath)")
}
