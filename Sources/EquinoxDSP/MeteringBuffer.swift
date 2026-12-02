import Foundation
import Accelerate

/// Lock-free single-producer, single-consumer (SPSC) metering buffer.
/// Pre-allocates FFT setup and Hann window once for ultra-low CPU usage.
public final class MeteringBuffer: @unchecked Sendable {
    public let capacity: Int
    private let buffer: UnsafeMutablePointer<Float>
    private var writeIndex: Int = 0

    private var peakLeft: Float = 0
    private var peakRight: Float = 0

    // Pre-allocated FFT resources (UI thread only)
    private let fftSize = 512
    private let log2n: vDSP_Length = 9 // log2(512)
    private let fftSetup: FFTSetup?
    private let hannWindow: [Float]

    public init(capacity: Int = 2048) {
        let size = max(512, capacity)
        self.capacity = size
        self.buffer = UnsafeMutablePointer<Float>.allocate(capacity: size)
        self.buffer.initialize(repeating: 0, count: size)
        self.fftSetup = vDSP_create_fftsetup(9, FFTRadix(kFFTRadix2))
        var win = [Float](repeating: 0, count: 512)
        vDSP_hann_window(&win, 512, Int32(vDSP_HANN_NORM))
        self.hannWindow = win
    }

    deinit {
        if let setup = fftSetup {
            vDSP_destroy_fftsetup(setup)
        }
        buffer.deallocate()
    }

    /// Called on real-time audio thread. Zero allocations, zero locks.
    @inline(__always)
    public func push(left: UnsafePointer<Float>, right: UnsafePointer<Float>, frameCount: Int) {
        var maxL: Float = 0
        var maxR: Float = 0
        var idx = writeIndex
        let cap = capacity

        for i in 0..<frameCount {
            let l = left[i]
            let r = right[i]
            let al = abs(l)
            let ar = abs(r)
            if al > maxL { maxL = al }
            if ar > maxR { maxR = ar }
            buffer[idx] = 0.5 * (l + r)
            idx += 1
            if idx >= cap { idx = 0 }
        }

        writeIndex = idx
        peakLeft = max(maxL, peakLeft * 0.85)
        peakRight = max(maxR, peakRight * 0.85)
    }

    /// Called on UI thread to read current stereo peak levels (0.0 ... 1.0+).
    public func readPeaks() -> (left: Float, right: Float) {
        let l = peakLeft
        let r = peakRight
        peakLeft *= 0.65
        peakRight *= 0.65
        return (l, r)
    }

    /// Called on UI thread to compute 10-band normalized spectrum magnitudes (0.0 ... 1.0).
    public func computeSpectrumBands(sampleRate: Double = 48000) -> [Float] {
        guard peakLeft > 1e-5 || peakRight > 1e-5,
              let setup = fftSetup else {
            return Array(repeating: 0, count: EQConstants.bandCount)
        }

        var samples = [Float](repeating: 0, count: fftSize)
        var startIdx = writeIndex - fftSize
        if startIdx < 0 { startIdx += capacity }

        for i in 0..<fftSize {
            samples[i] = buffer[(startIdx + i) % capacity]
        }

        vDSP_vmul(samples, 1, hannWindow, 1, &samples, 1, vDSP_Length(fftSize))

        let halfN = fftSize / 2
        var realp = [Float](repeating: 0, count: halfN)
        var imagp = [Float](repeating: 0, count: halfN)
        var magnitudes = [Float](repeating: 0, count: halfN)

        realp.withUnsafeMutableBufferPointer { rBuf in
            imagp.withUnsafeMutableBufferPointer { iBuf in
                var split = DSPSplitComplex(realp: rBuf.baseAddress!, imagp: iBuf.baseAddress!)
                samples.withUnsafeBufferPointer { sBuf in
                    sBuf.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: halfN) { complexPtr in
                        vDSP_ctoz(complexPtr, 2, &split, 1, vDSP_Length(halfN))
                    }
                }
                vDSP_fft_zrip(setup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                vDSP_zvmags(&split, 1, &magnitudes, 1, vDSP_Length(halfN))
            }
        }

        let binHz = sampleRate / Double(fftSize)
        var bands = [Float](repeating: 0, count: EQConstants.bandCount)
        for (i, centerFreq) in EQConstants.bandFrequencies.enumerated() {
            let lowFreq = centerFreq / 1.414
            let highFreq = centerFreq * 1.414
            let lowBin = max(1, Int(lowFreq / binHz))
            let highBin = min(halfN - 1, max(lowBin, Int(highFreq / binHz)))

            var sum: Float = 0
            for bin in lowBin...highBin {
                sum += magnitudes[bin]
            }
            let avg = sum / Float(max(1, highBin - lowBin + 1))
            let rms = sqrt(avg) / Float(fftSize)
            let db = 20.0 * log10(max(rms, 1e-6))
            bands[i] = max(0.0, min(1.0, (db + 60.0) / 60.0))
        }
        return bands
    }
}
