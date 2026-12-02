import Foundation
import Accelerate

/// Lock-free single-producer, single-consumer (SPSC) metering buffer.
/// Audio thread writes mono-summed samples & peak levels without locking or allocating.
/// UI thread reads recent samples and computes 10-band spectrum levels via vDSP FFT.
public final class MeteringBuffer: @unchecked Sendable {
    public let capacity: Int
    private let buffer: UnsafeMutablePointer<Float>
    private var writeIndex: Int = 0

    // Peak levels (written by audio thread, read by UI thread)
    private var peakLeft: Float = 0
    private var peakRight: Float = 0

    public init(capacity: Int = 2048) {
        let size = max(512, capacity)
        self.capacity = size
        self.buffer = UnsafeMutablePointer<Float>.allocate(capacity: size)
        self.buffer.initialize(repeating: 0, count: size)
    }

    deinit {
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
        peakLeft *= 0.7
        peakRight *= 0.7
        return (l, r)
    }

    /// Called on UI thread to compute 10-band normalized spectrum magnitudes (0.0 ... 1.0).
    public func computeSpectrumBands(sampleRate: Double = 48000) -> [Float] {
        let fftSize = 1024
        guard capacity >= fftSize else { return Array(repeating: 0, count: EQConstants.bandCount) }

        var samples = [Float](repeating: 0, count: fftSize)
        var startIdx = writeIndex - fftSize
        if startIdx < 0 { startIdx += capacity }

        for i in 0..<fftSize {
            samples[i] = buffer[(startIdx + i) % capacity]
        }

        // Apply Hann window
        var window = [Float](repeating: 0, count: fftSize)
        vDSP_hann_window(&window, vDSP_Length(fftSize), Int32(vDSP_HANN_NORM))
        vDSP_vmul(samples, 1, window, 1, &samples, 1, vDSP_Length(fftSize))

        let log2n = vDSP_Length(log2(Float(fftSize)))
        guard let fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2)) else {
            return Array(repeating: 0, count: EQConstants.bandCount)
        }
        defer { vDSP_destroy_fftsetup(fftSetup) }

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
                vDSP_fft_zrip(fftSetup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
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
            // Map -60 dB .. 0 dB to 0.0 .. 1.0
            let normalized = max(0.0, min(1.0, (db + 60.0) / 60.0))
            bands[i] = normalized
        }
        return bands
    }
}
