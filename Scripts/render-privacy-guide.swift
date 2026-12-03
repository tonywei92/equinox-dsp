import Foundation
import AppKit

// Renders a crisp, Retina-quality macOS System Settings -> Privacy & Security
// ("Open Anyway") visual installation guide for Equinox.

let W: CGFloat = 1480
let H: CGFloat = 820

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

func drawText(
    _ str: String,
    at pt: CGPoint,
    size: CGFloat,
    weight: NSFont.Weight = .regular,
    color: NSColor = .white
) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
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
    lineSpacing: CGFloat = 3
) {
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    para.lineSpacing = lineSpacing
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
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

// ============================================================
// 1. Studio dark macOS wallpaper background (matches menu-preview.png)
// ============================================================
let bgGrad = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.03, green: 0.04, blue: 0.08, alpha: 1),
    CGColor(red: 0.07, green: 0.09, blue: 0.16, alpha: 1),
    CGColor(red: 0.03, green: 0.03, blue: 0.06, alpha: 1)
] as CFArray, locations: [0, 0.5, 1])!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: H), end: CGPoint(x: W, y: 0), options: [])

let glow1 = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.22),
    CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow1, startCenter: CGPoint(x: 280, y: 360), startRadius: 10, endCenter: CGPoint(x: 280, y: 360), endRadius: 420, options: [])

let glow2 = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.20),
    CGColor(red: 0.18, green: 0.83, blue: 0.75, alpha: 0.0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow2, startCenter: CGPoint(x: 1180, y: 480), startRadius: 10, endCenter: CGPoint(x: 1180, y: 480), endRadius: 440, options: [])

let accentOrange = CGColor(red: 1.0, green: 0.353, blue: 0.122, alpha: 1.0) // #FF5A1F
let macBlue = CGColor(red: 0.04, green: 0.518, blue: 1.0, alpha: 1.0)       // #0A84FF

// Helper: Step header pill
func drawStepBadge(number: String, title: String, x: CGFloat, y: CGFloat) {
    fillRounded(CGRect(x: x, y: y, width: 28, height: 28), radius: 14, color: accentOrange)
    drawTextCentered(number, in: CGRect(x: x, y: y + 1, width: 28, height: 26), size: 14, weight: .bold, color: .white)
    drawText(title, at: CGPoint(x: x + 38, y: y + 4), size: 17, weight: .semibold, color: NSColor(white: 0.94, alpha: 1))
}

// ============================================================
// 2. STEP 1 (Left): macOS Gatekeeper "Not Opened" Alert
// ============================================================
let alertW: CGFloat = 336
let alertH: CGFloat = 412
let alertX: CGFloat = 56
let alertY: CGFloat = 216

drawStepBadge(number: "1", title: "Click Done on the macOS alert", x: alertX, y: 744)

// Subtle backing label below step 1 badge
drawText("When opening Equinox for the first time", at: CGPoint(x: alertX + 38, y: 718), size: 13.5, weight: .regular, color: NSColor(white: 0.62, alpha: 1))

// Alert card with macOS drop shadow
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 52, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.72))
fillRounded(CGRect(x: alertX, y: alertY, width: alertW, height: alertH), radius: 20, color: CGColor(red: 0.155, green: 0.16, blue: 0.185, alpha: 0.98))
ctx.restoreGState()
strokeRounded(CGRect(x: alertX, y: alertY, width: alertW, height: alertH), radius: 20, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.16), width: 1.2)

// Equinox AppIcon (84x84)
let iconSize: CGFloat = 84
let iconRect = CGRect(x: alertX + (alertW - iconSize) / 2, y: alertY + alertH - 32 - iconSize, width: iconSize, height: iconSize)
let rootDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let appIconURL = rootDir.appendingPathComponent("Resources/AppIcon.png")
if let appIcon = NSImage(contentsOf: appIconURL) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.45))
    appIcon.draw(in: iconRect)
    ctx.restoreGState()
} else {
    fillRounded(iconRect, radius: 18, color: CGColor(red: 0.18, green: 0.2, blue: 0.28, alpha: 1))
}

// Small yellow caution triangle badge at bottom-right of icon
let badgeCenter = CGPoint(x: iconRect.maxX - 8, y: iconRect.minY + 10)
let triPath = CGMutablePath()
triPath.move(to: CGPoint(x: badgeCenter.x, y: badgeCenter.y + 15))
triPath.addLine(to: CGPoint(x: badgeCenter.x - 16, y: badgeCenter.y - 12))
triPath.addLine(to: CGPoint(x: badgeCenter.x + 16, y: badgeCenter.y - 12))
triPath.closeSubpath()
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.55))
ctx.setFillColor(CGColor(red: 1.0, green: 0.80, blue: 0.12, alpha: 1.0))
ctx.addPath(triPath)
ctx.fillPath()
ctx.restoreGState()
drawTextCentered("!", in: CGRect(x: badgeCenter.x - 10, y: badgeCenter.y - 11, width: 20, height: 22), size: 15, weight: .heavy, color: NSColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1))

// Alert title & body
drawTextCentered(
    "“Equinox” Not Opened",
    in: CGRect(x: alertX + 24, y: alertY + alertH - 158, width: alertW - 48, height: 28),
    size: 17.5,
    weight: .bold,
    color: .white
)

drawTextCentered(
    "Apple could not verify “Equinox” is free of malware that may harm your Mac or compromise your privacy.",
    in: CGRect(x: alertX + 26, y: alertY + alertH - 252, width: alertW - 52, height: 84),
    size: 13.5,
    weight: .regular,
    color: NSColor(white: 0.78, alpha: 1),
    lineSpacing: 3.5
)

// Buttons: Move to Trash (top) & Done (bottom, primary + highlighted)
let btnX = alertX + 24
let btnW = alertW - 48
let btnH: CGFloat = 36

let trashBtnRect = CGRect(x: btnX, y: alertY + 74, width: btnW, height: btnH)
fillRounded(trashBtnRect, radius: 9, color: CGColor(red: 0.25, green: 0.26, blue: 0.29, alpha: 1))
strokeRounded(trashBtnRect, radius: 9, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08), width: 1)
drawTextCentered("Move to Trash", in: trashBtnRect, size: 14.5, weight: .medium, color: NSColor(white: 0.88, alpha: 1))

let doneBtnRect = CGRect(x: btnX, y: alertY + 26, width: btnW, height: btnH)
fillRounded(doneBtnRect, radius: 9, color: macBlue)
drawTextCentered("Done", in: doneBtnRect, size: 14.5, weight: .semibold, color: .white)

// Orange highlight ring around Done button
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 12, color: CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.65))
strokeRounded(doneBtnRect.insetBy(dx: -4, dy: -4), radius: 12, color: accentOrange, width: 2.5)
ctx.restoreGState()

// Helpful hint under Alert card
drawTextCentered(
    "Click Done (not Move to Trash)",
    in: CGRect(x: alertX, y: alertY - 42, width: alertW, height: 24),
    size: 13,
    weight: .medium,
    color: NSColor(red: 1.0, green: 0.56, blue: 0.36, alpha: 1)
)

// ============================================================
// Connector Arrow between Step 1 & Step 2
// ============================================================
let arrowMidY: CGFloat = 422
let arrowStartX: CGFloat = alertX + alertW + 18
let arrowEndX: CGFloat = 468
ctx.saveGState()
ctx.setStrokeColor(CGColor(red: 1.0, green: 0.45, blue: 0.24, alpha: 0.85))
ctx.setLineWidth(2.8)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.move(to: CGPoint(x: arrowStartX, y: arrowMidY))
ctx.addLine(to: CGPoint(x: arrowEndX, y: arrowMidY))
ctx.move(to: CGPoint(x: arrowEndX - 11, y: arrowMidY + 9))
ctx.addLine(to: CGPoint(x: arrowEndX, y: arrowMidY))
ctx.addLine(to: CGPoint(x: arrowEndX - 11, y: arrowMidY - 9))
ctx.strokePath()
ctx.restoreGState()

// ============================================================
// 3. STEP 2 (Right): macOS System Settings -> Privacy & Security
// ============================================================
let winX: CGFloat = 486
let winY: CGFloat = 94
let winW: CGFloat = 938
let winH: CGFloat = 602
let sidebarW: CGFloat = 250

drawStepBadge(number: "2", title: "Open System Settings → Privacy & Security → Open Anyway", x: winX, y: 744)
drawText("Scroll down to the Security section and click Open Anyway next to Equinox", at: CGPoint(x: winX + 38, y: 718), size: 13.5, weight: .regular, color: NSColor(white: 0.62, alpha: 1))

// Window shadow & body
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 64, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.74))
fillRounded(CGRect(x: winX, y: winY, width: winW, height: winH), radius: 16, color: CGColor(red: 0.125, green: 0.13, blue: 0.155, alpha: 0.99))
ctx.restoreGState()

// Clip inside window for sidebar + detail pane
ctx.saveGState()
let winClip = CGPath(roundedRect: CGRect(x: winX, y: winY, width: winW, height: winH), cornerWidth: 16, cornerHeight: 16, transform: nil)
ctx.addPath(winClip)
ctx.clip()

// Sidebar background
ctx.setFillColor(CGColor(red: 0.155, green: 0.16, blue: 0.19, alpha: 1))
ctx.fill(CGRect(x: winX, y: winY, width: sidebarW, height: winH))

// Sidebar right divider
ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.48))
ctx.fill(CGRect(x: winX + sidebarW, y: winY, width: 1, height: winH))

// Detail pane subtle top toolbar divider
let toolbarH: CGFloat = 54
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.06))
ctx.fill(CGRect(x: winX + sidebarW + 1, y: winY + winH - toolbarH, width: winW - sidebarW - 1, height: 1))

// Traffic lights
let tlY = winY + winH - 28
let tlColors: [CGColor] = [
    CGColor(red: 1.0, green: 0.37, blue: 0.34, alpha: 1),
    CGColor(red: 1.0, green: 0.74, blue: 0.18, alpha: 1),
    CGColor(red: 0.15, green: 0.79, blue: 0.25, alpha: 1)
]
for (idx, col) in tlColors.enumerated() {
    fillRounded(CGRect(x: winX + 18 + CGFloat(idx) * 20, y: tlY, width: 12, height: 12), radius: 6, color: col)
}

// Sidebar Search box
let searchRect = CGRect(x: winX + 16, y: winY + winH - 80, width: sidebarW - 32, height: 32)
fillRounded(searchRect, radius: 8, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
strokeRounded(searchRect, radius: 8, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.08), width: 1)
drawSymbol("magnifyingglass", in: CGRect(x: searchRect.minX + 9, y: searchRect.minY + 8, width: 16, height: 16), color: NSColor(white: 0.56, alpha: 1), pointSize: 13)
drawText("Search", at: CGPoint(x: searchRect.minX + 31, y: searchRect.minY + 7), size: 13.5, weight: .regular, color: NSColor(white: 0.52, alpha: 1))

// Sidebar items
struct SidebarItem {
    let title: String
    let symbol: String
    let tint: CGColor
    let selected: Bool
    let gapBefore: Bool
}

let sidebarItems: [SidebarItem] = [
    SidebarItem(title: "Notifications", symbol: "bell.badge.fill", tint: CGColor(red: 0.98, green: 0.27, blue: 0.25, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Sound", symbol: "speaker.wave.3.fill", tint: CGColor(red: 0.98, green: 0.22, blue: 0.37, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Focus", symbol: "moon.fill", tint: CGColor(red: 0.42, green: 0.35, blue: 0.95, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "General", symbol: "gear", tint: CGColor(red: 0.55, green: 0.56, blue: 0.60, alpha: 1), selected: false, gapBefore: true),
    SidebarItem(title: "Appearance", symbol: "paintbrush.fill", tint: CGColor(red: 0.24, green: 0.52, blue: 0.96, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Accessibility", symbol: "accessibility", tint: CGColor(red: 0.08, green: 0.52, blue: 0.98, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Control Center", symbol: "switch.2", tint: CGColor(red: 0.55, green: 0.56, blue: 0.60, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Desktop & Dock", symbol: "dock.rectangle", tint: CGColor(red: 0.14, green: 0.48, blue: 0.92, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Displays", symbol: "sun.max.fill", tint: CGColor(red: 0.18, green: 0.56, blue: 0.98, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Privacy & Security", symbol: "hand.raised.fill", tint: CGColor(red: 0.12, green: 0.52, blue: 0.98, alpha: 1), selected: true, gapBefore: true),
    SidebarItem(title: "Lock Screen", symbol: "lock.fill", tint: CGColor(red: 0.44, green: 0.45, blue: 0.49, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Touch ID & Password", symbol: "touchid", tint: CGColor(red: 0.94, green: 0.25, blue: 0.46, alpha: 1), selected: false, gapBefore: false),
    SidebarItem(title: "Users & Groups", symbol: "person.2.fill", tint: CGColor(red: 0.22, green: 0.54, blue: 0.96, alpha: 1), selected: false, gapBefore: false),
]

var sy = winY + winH - 122
for item in sidebarItems {
    if item.gapBefore {
        sy -= 11
    }
    let rowRect = CGRect(x: winX + 12, y: sy, width: sidebarW - 24, height: 32)
    if item.selected {
        fillRounded(rowRect, radius: 8, color: macBlue)
        // Subtle orange highlight border so user spots Privacy & Security immediately
        strokeRounded(rowRect.insetBy(dx: -2, dy: -2), radius: 10, color: accentOrange, width: 2.0)
    }

    let tileRect = CGRect(x: rowRect.minX + 8, y: rowRect.minY + 5, width: 22, height: 22)
    fillRounded(tileRect, radius: 5.5, color: item.selected ? CGColor(red: 1, green: 1, blue: 1, alpha: 0.24) : item.tint)
    drawSymbol(item.symbol, in: tileRect.insetBy(dx: 3.5, dy: 3.5), color: .white, pointSize: 12, weight: .semibold)

    drawText(
        item.title,
        at: CGPoint(x: tileRect.maxX + 10, y: rowRect.minY + 7),
        size: 13.5,
        weight: item.selected ? .semibold : .regular,
        color: item.selected ? .white : NSColor(white: 0.86, alpha: 1)
    )
    sy -= 34
}

// ============================================================
// Detail Pane Header & Content
// ============================================================
let paneX = winX + sidebarW + 1
let paneW = winW - sidebarW - 1
let contentX = paneX + 34
let contentW = paneW - 68

// Back / Forward chevrons + title
drawSymbol("chevron.left", in: CGRect(x: paneX + 20, y: winY + winH - 37, width: 16, height: 18), color: NSColor(white: 0.65, alpha: 1), pointSize: 15, weight: .medium)
drawSymbol("chevron.right", in: CGRect(x: paneX + 46, y: winY + winH - 37, width: 16, height: 18), color: NSColor(white: 0.34, alpha: 1), pointSize: 15, weight: .medium)
drawText("Privacy & Security", at: CGPoint(x: paneX + 78, y: winY + winH - 38), size: 17, weight: .semibold, color: .white)

// Scrollbar track on right edge (showing scrolled down position)
fillRounded(CGRect(x: winX + winW - 10, y: winY + 46, width: 6, height: 132), radius: 3, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))

// Top scrolled-past card (subtle context: Analytics & Improvements + Apple Advertising)
let topCardY = winY + winH - 160
let topCardRect = CGRect(x: contentX, y: topCardY, width: contentW, height: 84)
fillRounded(topCardRect, radius: 11, color: CGColor(red: 0.165, green: 0.172, blue: 0.20, alpha: 0.72))
strokeRounded(topCardRect, radius: 11, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.06), width: 1)

// Row A
let analyticsTile = CGRect(x: contentX + 14, y: topCardY + 51, width: 24, height: 24)
fillRounded(analyticsTile, radius: 6, color: CGColor(red: 0.22, green: 0.48, blue: 0.88, alpha: 0.8))
drawSymbol("chart.bar.xaxis", in: analyticsTile.insetBy(dx: 4, dy: 4), color: .white, pointSize: 12)
drawText("Analytics & Improvements", at: CGPoint(x: analyticsTile.maxX + 12, y: topCardY + 54), size: 13.5, weight: .regular, color: NSColor(white: 0.66, alpha: 1))
drawSymbol("chevron.right", in: CGRect(x: topCardRect.maxX - 26, y: topCardY + 56, width: 12, height: 14), color: NSColor(white: 0.4, alpha: 1), pointSize: 12)

ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.06))
ctx.fill(CGRect(x: contentX + 14, y: topCardY + 42, width: contentW - 28, height: 1))

// Row B
let adTile = CGRect(x: contentX + 14, y: topCardY + 9, width: 24, height: 24)
fillRounded(adTile, radius: 6, color: CGColor(red: 0.20, green: 0.50, blue: 0.92, alpha: 0.8))
drawSymbol("megaphone.fill", in: adTile.insetBy(dx: 4, dy: 4), color: .white, pointSize: 12)
drawText("Apple Advertising", at: CGPoint(x: adTile.maxX + 12, y: topCardY + 12), size: 13.5, weight: .regular, color: NSColor(white: 0.66, alpha: 1))
drawSymbol("chevron.right", in: CGRect(x: topCardRect.maxX - 26, y: topCardY + 14, width: 12, height: 14), color: NSColor(white: 0.4, alpha: 1), pointSize: 12)

// ============================================================
// SECURITY SECTION (Main Focus!)
// ============================================================
let secHeaderY = topCardY - 40
drawText("Security", at: CGPoint(x: contentX + 4, y: secHeaderY), size: 15, weight: .bold, color: .white)

let secCardH: CGFloat = 128
let secCardY = secHeaderY - secCardH - 12
let secCardRect = CGRect(x: contentX, y: secCardY, width: contentW, height: secCardH)
fillRounded(secCardRect, radius: 12, color: CGColor(red: 0.175, green: 0.182, blue: 0.215, alpha: 1))
strokeRounded(secCardRect, radius: 12, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.10), width: 1)

// Row 1: Allow applications from [ App Store & Known Developers ↕ ]
let allowRowY = secCardY + secCardH - 52
drawText("Allow applications from", at: CGPoint(x: contentX + 16, y: allowRowY + 16), size: 14, weight: .regular, color: NSColor(white: 0.92, alpha: 1))

let dropW: CGFloat = 262
let dropRect = CGRect(x: secCardRect.maxX - dropW - 16, y: allowRowY + 10, width: dropW, height: 30)
fillRounded(dropRect, radius: 7, color: CGColor(red: 0.27, green: 0.28, blue: 0.32, alpha: 1))
strokeRounded(dropRect, radius: 7, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.10), width: 1)
drawText("App Store & Known Developers", at: CGPoint(x: dropRect.minX + 12, y: dropRect.minY + 6), size: 13, weight: .regular, color: NSColor(white: 0.92, alpha: 1))
drawSymbol("chevron.up.chevron.down", in: CGRect(x: dropRect.maxX - 22, y: dropRect.minY + 7, width: 14, height: 16), color: NSColor(white: 0.72, alpha: 1), pointSize: 11, weight: .semibold)

// Hairline divider between Row 1 and Row 2
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
ctx.fill(CGRect(x: contentX + 16, y: secCardY + 74, width: contentW - 32, height: 1))

// Row 2: Highlighted Blocked App row ("Equinox" was blocked to protect your Mac. [ Open Anyway ])
let blockedRowRect = CGRect(x: contentX + 8, y: secCardY + 9, width: contentW - 16, height: 56)
fillRounded(blockedRowRect, radius: 9, color: CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.11))
strokeRounded(blockedRowRect, radius: 9, color: CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.45), width: 1.5)

drawText(
    "“Equinox” was blocked to protect your Mac.",
    at: CGPoint(x: contentX + 20, y: secCardY + 28),
    size: 14.5,
    weight: .semibold,
    color: .white
)

// "Open Anyway" button with strong orange callout focus ring
let openBtnW: CGFloat = 128
let openBtnH: CGFloat = 34
let openBtnRect = CGRect(x: secCardRect.maxX - openBtnW - 20, y: secCardY + 20, width: openBtnW, height: openBtnH)
fillRounded(openBtnRect, radius: 8, color: CGColor(red: 0.30, green: 0.31, blue: 0.36, alpha: 1))
strokeRounded(openBtnRect, radius: 8, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.16), width: 1)
drawTextCentered("Open Anyway", in: openBtnRect, size: 13.5, weight: .semibold, color: .white)

// Glowing orange highlight ring around "Open Anyway"
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 14, color: CGColor(red: 1.0, green: 0.35, blue: 0.12, alpha: 0.85))
strokeRounded(openBtnRect.insetBy(dx: -4, dy: -4), radius: 11, color: accentOrange, width: 2.8)
ctx.restoreGState()

// ============================================================
// Bottom Settings Card (FileVault & Lockdown Mode for authenticity)
// ============================================================
let botCardH: CGFloat = 94
let botCardY = secCardY - botCardH - 64
let botCardRect = CGRect(x: contentX, y: botCardY, width: contentW, height: botCardH)
fillRounded(botCardRect, radius: 11, color: CGColor(red: 0.165, green: 0.172, blue: 0.20, alpha: 0.85))
strokeRounded(botCardRect, radius: 11, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.07), width: 1)

drawText("FileVault", at: CGPoint(x: contentX + 16, y: botCardY + 60), size: 14, weight: .regular, color: NSColor(white: 0.82, alpha: 1))
drawText("On", at: CGPoint(x: botCardRect.maxX - 54, y: botCardY + 60), size: 13.5, weight: .regular, color: NSColor(white: 0.52, alpha: 1))
drawSymbol("chevron.right", in: CGRect(x: botCardRect.maxX - 26, y: botCardY + 62, width: 12, height: 14), color: NSColor(white: 0.42, alpha: 1), pointSize: 12)

ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.06))
ctx.fill(CGRect(x: contentX + 16, y: botCardY + 47, width: contentW - 32, height: 1))

drawText("Lockdown Mode", at: CGPoint(x: contentX + 16, y: botCardY + 14), size: 14, weight: .regular, color: NSColor(white: 0.82, alpha: 1))
drawText("Off", at: CGPoint(x: botCardRect.maxX - 56, y: botCardY + 14), size: 13.5, weight: .regular, color: NSColor(white: 0.52, alpha: 1))
drawSymbol("chevron.right", in: CGRect(x: botCardRect.maxX - 26, y: botCardY + 16, width: 12, height: 14), color: NSColor(white: 0.42, alpha: 1), pointSize: 12)

// Callout pill sitting cleanly in the gap below "Open Anyway" (zero overlap!)
let calloutW: CGFloat = 236
let calloutH: CGFloat = 34
let calloutX = openBtnRect.maxX - calloutW
let calloutY = secCardY - 48
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 18, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.55))
fillRounded(CGRect(x: calloutX, y: calloutY, width: calloutW, height: calloutH), radius: 17, color: accentOrange)
ctx.restoreGState()
// Little upward pointer triangle centered under Open Anyway button
let ptrX = openBtnRect.midX
let ptrPath = CGMutablePath()
ptrPath.move(to: CGPoint(x: ptrX - 8, y: calloutY + calloutH - 1))
ptrPath.addLine(to: CGPoint(x: ptrX, y: calloutY + calloutH + 9))
ptrPath.addLine(to: CGPoint(x: ptrX + 8, y: calloutY + calloutH - 1))
ptrPath.closeSubpath()
ctx.setFillColor(accentOrange)
ctx.addPath(ptrPath)
ctx.fillPath()

drawTextCentered(
    "Click Open Anyway, then confirm",
    in: CGRect(x: calloutX, y: calloutY + 1, width: calloutW, height: calloutH - 2),
    size: 13,
    weight: .bold,
    color: .white
)

ctx.restoreGState() // End window clip

// Outer crisp window stroke
strokeRounded(CGRect(x: winX, y: winY, width: winW, height: winH), radius: 16, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.16), width: 1.2)

// ============================================================
// 4. Bottom Footer Tip Bar
// ============================================================
let footerW: CGFloat = 940
let footerH: CGFloat = 38
let footerRect = CGRect(x: (W - footerW) / 2, y: 30, width: footerW, height: footerH)
fillRounded(footerRect, radius: 19, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.06))
strokeRounded(footerRect, radius: 19, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.10), width: 1)
drawTextCentered(
    "After clicking Open Anyway, confirm with Touch ID or your Mac password. You only need to do this once.",
    in: footerRect,
    size: 13.5,
    weight: .medium,
    color: NSColor(white: 0.78, alpha: 1)
)

NSGraphicsContext.restoreGraphicsState()

let outURL = rootDir.appendingPathComponent("Resources/privacy-open-anyway.png")
let pngData = rep.representation(using: .png, properties: [:])!
try pngData.write(to: outURL)
print("Saved: \(outURL.path)")
