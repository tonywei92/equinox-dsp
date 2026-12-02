import SwiftUI
import AppKit
import QuartzCore
import EquinoxDSP

/// Ultra-lightweight GPU-composited 60fps spectrum bars using raw CoreAnimation CALayers.
/// Zero SwiftUI diffing, zero Canvas/CGContext tessellation — just 10 GPU-scaled CALayers.
private final class HardwareSpectrumNSView: NSView {
    private var barLayers: [CALayer] = []
    private var lastBounds: CGRect = .zero

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.masksToBounds = true
        setupBars()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        setupBars()
    }

    private func setupBars() {
        guard let root = layer else { return }
        let accent = NSColor.controlAccentColor.withAlphaComponent(0.26).cgColor
        for _ in 0..<EQConstants.bandCount {
            let bar = CALayer()
            bar.backgroundColor = accent
            bar.cornerRadius = 3
            bar.anchorPoint = CGPoint(x: 0.5, y: 0.0) // Grow upward from bottom
            bar.actions = ["bounds": NSNull(), "position": NSNull(), "transform": NSNull()]
            root.addSublayer(bar)
            barLayers.append(bar)
        }
    }

    override func layout() {
        super.layout()
        guard bounds != lastBounds, bounds.width > 0, bounds.height > 0 else { return }
        lastBounds = bounds
        let barWidth = max(4, (bounds.width / CGFloat(EQConstants.bandCount)) * 0.42)
        let maxH = max(4, bounds.height - 12)
        let logMin = log10(20.0)
        let logMax = log10(20000.0)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for i in 0..<barLayers.count {
            let freq = EQConstants.bandFrequencies[i]
            let t = (log10(freq) - logMin) / (logMax - logMin)
            let x = CGFloat(t) * bounds.width
            barLayers[i].bounds = CGRect(x: 0, y: 0, width: barWidth, height: maxH)
            barLayers[i].position = CGPoint(x: x, y: 4)
            barLayers[i].transform = CATransform3DMakeScale(1, 0.02, 1)
        }
        CATransaction.commit()
    }

    func update(bands: [Float]) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for i in 0..<min(bands.count, barLayers.count) {
            let scaleY = max(0.02, min(1.0, CGFloat(bands[i])))
            barLayers[i].transform = CATransform3DMakeScale(1, scaleY, 1)
        }
        CATransaction.commit()
    }
}

private struct SpectrumBarsLayer: NSViewRepresentable {
    let spectrum: SpectrumModel

    func makeNSView(context: Context) -> HardwareSpectrumNSView {
        let view = HardwareSpectrumNSView()
        let id = UUID()
        context.coordinator.id = id
        spectrum.registerListener(id: id) { [weak view] bands in
            view?.update(bands: bands)
        }
        return view
    }

    func updateNSView(_ nsView: HardwareSpectrumNSView, context: Context) {}

    static func dismantleNSView(_ nsView: HardwareSpectrumNSView, coordinator: Coordinator) {
        coordinator.onDismantle?()
    }

    func makeCoordinator() -> Coordinator {
        let coord = Coordinator()
        let model = spectrum
        coord.onDismantle = { [weak model, weak coord] in
            if let id = coord?.id {
                model?.unregisterListener(id: id)
            }
        }
        return coord
    }

    final class Coordinator {
        var id: UUID?
        var onDismantle: (() -> Void)?
    }
}

/// Interactive 10-band EQ frequency response curve with isolated live spectrum visualizer.
struct EQCurveView: View {
    let parameters: DSPParameters
    let spectrum: SpectrumModel
    let compact: Bool
    var onBandChange: ((Int, Float) -> Void)?

    @State private var draggingBand: Int? = nil

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Subtle background gradient
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.primary.opacity(0.05),
                                Color.primary.opacity(0.02)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    )

                // Isolated live spectrum bars (only this layer redraws at 15 Hz)
                SpectrumBarsLayer(spectrum: spectrum)

                // Static grid + mathematical EQ curve (only redraws when EQ parameters change)
                Canvas { context, size in
                    let dbLines: [Double] = [-12, -6, 0, 6, 12]
                    for db in dbLines {
                        let y = yPosition(forDB: db, height: size.height)
                        var path = Path()
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        let isZero = db == 0
                        context.stroke(
                            path,
                            with: .color(Color.primary.opacity(isZero ? 0.22 : 0.08)),
                            style: StrokeStyle(lineWidth: isZero ? 1.0 : 0.75, dash: isZero ? [] : [3, 3])
                        )
                    }

                    // Smooth mathematical EQ frequency response curve
                    let samples = 64
                    var curvePath = Path()
                    var fillPath = Path()
                    let zeroY = yPosition(forDB: 0, height: size.height)

                    for s in 0...samples {
                        let t = Double(s) / Double(samples)
                        let freq = 20.0 * pow(1000.0, t) // 20 Hz .. 20 kHz log scale
                        let db = parameters.isEnabled
                            ? parameters.eqResponseDB(at: freq)
                            : 0.0
                        let clampedDB = min(max(db, -14.0), 14.0)
                        let pt = CGPoint(
                            x: CGFloat(t) * size.width,
                            y: yPosition(forDB: clampedDB, height: size.height)
                        )
                        if s == 0 {
                            curvePath.move(to: pt)
                            fillPath.move(to: CGPoint(x: pt.x, y: zeroY))
                            fillPath.addLine(to: pt)
                        } else {
                            curvePath.addLine(to: pt)
                            fillPath.addLine(to: pt)
                        }
                    }
                    fillPath.addLine(to: CGPoint(x: size.width, y: zeroY))
                    fillPath.closeSubpath()

                    let strokeColor = parameters.isEnabled ? Color.accentColor : Color.secondary
                    context.fill(
                        fillPath,
                        with: .linearGradient(
                            Gradient(colors: [strokeColor.opacity(0.25), strokeColor.opacity(0.02)]),
                            startPoint: CGPoint(x: 0, y: 0),
                            endPoint: CGPoint(x: 0, y: size.height)
                        )
                    )
                    context.stroke(
                        curvePath,
                        with: .color(strokeColor),
                        style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                    )
                }

                // Interactive band control nodes
                if onBandChange != nil {
                    ForEach(0..<EQConstants.bandCount, id: \.self) { index in
                        let freq = EQConstants.bandFrequencies[index]
                        let gain = Double(parameters.bandGainsDB[index])
                        let x = xPosition(forFrequency: freq, width: w)
                        let y = yPosition(forDB: gain, height: h)
                        let isDragging = draggingBand == index

                        Circle()
                            .fill(parameters.isEnabled ? Color.accentColor : Color.secondary)
                            .frame(width: isDragging ? 13 : (compact ? 8 : 10), height: isDragging ? 13 : (compact ? 8 : 10))
                            .overlay(
                                Circle()
                                    .stroke(Color(nsColor: .windowBackgroundColor), lineWidth: 1.5)
                            )
                            .position(x: x, y: y)
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        draggingBand = index
                                        let newDB = dbValue(forY: value.location.y, height: h)
                                        onBandChange?(index, Float(newDB))
                                    }
                                    .onEnded { _ in
                                        draggingBand = nil
                                    }
                            )
                    }
                }
            }
        }
    }

    private func xPosition(forFrequency freq: Double, width: CGFloat) -> CGFloat {
        let logMin = log10(20.0)
        let logMax = log10(20000.0)
        let t = (log10(max(20.0, min(20000.0, freq))) - logMin) / (logMax - logMin)
        return CGFloat(t) * width
    }

    private func yPosition(forDB db: Double, height: CGFloat) -> CGFloat {
        let padding: CGFloat = 12
        let usable = max(1, height - padding * 2)
        let norm = (14.0 - db) / 28.0
        return padding + CGFloat(norm) * usable
    }

    private func dbValue(forY y: CGFloat, height: CGFloat) -> Double {
        let padding: CGFloat = 12
        let usable = max(1, height - padding * 2)
        let norm = Double((y - padding) / usable)
        let db = 14.0 - norm * 28.0
        return min(max(db, -12.0), 12.0)
    }
}
