import Foundation
import Accelerate

/// Real-time-safe, zero-allocation damped comb filter for late reverberation.
private struct DampedCombFilter {
    private let buffer: UnsafeMutablePointer<Double>
    let capacity: Int
    var delaySamples: Int
    var writeIdx: Int = 0
    var filterStore: Double = 0.0

    init(capacity: Int) {
        self.capacity = max(64, capacity)
        self.delaySamples = min(self.capacity - 1, 1024)
        self.buffer = UnsafeMutablePointer<Double>.allocate(capacity: self.capacity)
        self.buffer.initialize(repeating: 0.0, count: self.capacity)
    }

    func deallocate() {
        buffer.deallocate()
    }

    mutating func reset() {
        buffer.initialize(repeating: 0.0, count: capacity)
        writeIdx = 0
        filterStore = 0.0
    }

    @inline(__always)
    mutating func process(_ input: Double, feedback: Double, damp1: Double, damp2: Double) -> Double {
        var readIdx = writeIdx - delaySamples
        if readIdx < 0 { readIdx += capacity }
        let output = buffer[readIdx]
        filterStore = output * damp2 + filterStore * damp1
        buffer[writeIdx] = input + filterStore * feedback
        writeIdx += 1
        if writeIdx >= capacity { writeIdx = 0 }
        return output
    }
}

/// Real-time-safe Schroeder all-pass diffuser.
private struct AllPassDiffuser {
    private let buffer: UnsafeMutablePointer<Double>
    let capacity: Int
    var delaySamples: Int
    var writeIdx: Int = 0

    init(capacity: Int) {
        self.capacity = max(32, capacity)
        self.delaySamples = min(self.capacity - 1, 256)
        self.buffer = UnsafeMutablePointer<Double>.allocate(capacity: self.capacity)
        self.buffer.initialize(repeating: 0.0, count: self.capacity)
    }

    func deallocate() {
        buffer.deallocate()
    }

    mutating func reset() {
        buffer.initialize(repeating: 0.0, count: capacity)
        writeIdx = 0
    }

    @inline(__always)
    mutating func process(_ input: Double, feedback: Double) -> Double {
        var readIdx = writeIdx - delaySamples
        if readIdx < 0 { readIdx += capacity }
        let bufOut = buffer[readIdx]
        let output = -input + bufOut
        buffer[writeIdx] = input + bufOut * feedback
        writeIdx += 1
        if writeIdx >= capacity { writeIdx = 0 }
        return output
    }
}

/// Real-time-safe stereo environmental processor:
/// - Pre-delay line
/// - 6-tap Early Reflections network
/// - 8-comb + 4-allpass algorithmic late reverberation with frequency-dependent damping
/// - SIMD-accelerated direct Convolution Reverb (supports loaded IRs or synthetic room IR)
/// - HRTF-inspired Binaural Headphone Spatializer (ITD, ILD, head-shadow filter, distance air absorption)
public final class EnvironmentalReverb: @unchecked Sendable {
    public private(set) var sampleRate: Double

    // Pre-delay + Early Reflections buffer (up to 350ms @ 192kHz = 67200)
    private let preDelayCap = 67200
    private let preDelayL: UnsafeMutablePointer<Double>
    private let preDelayR: UnsafeMutablePointer<Double>
    private var preDelayWriteIdx: Int = 0

    // Base comb delays (in samples @ 48kHz) — mutually prime for lush, metallic-free tail
    private let baseCombMs: [Double] = [29.7, 37.1, 41.1, 43.7]
    private let stereoSpreadMs: Double = 0.52
    private var combsL: [DampedCombFilter] = []
    private var combsR: [DampedCombFilter] = []

    // Base all-pass diffuser delays (ms)
    private let baseAllPassMs: [Double] = [5.1, 12.6]
    private var allPassL: [AllPassDiffuser] = []
    private var allPassR: [AllPassDiffuser] = []

    // Early reflection tap times (ms) & gains
    private let erTapMs: [Double] = [4.3, 11.7, 19.3, 27.1, 36.7, 47.9]
    private let erTapGainsL: [Double] = [0.75, 0.52, 0.64, 0.42, 0.50, 0.34]
    private let erTapGainsR: [Double] = [0.50, 0.72, 0.44, 0.62, 0.36, 0.48]

    // SIMD Direct Convolution Reverb (up to 1024 taps for ultra-low-latency zero-block-delay IR)
    public static let maxIRLength = 1024
    private let irL: UnsafeMutablePointer<Float>
    private let irR: UnsafeMutablePointer<Float>
    private var irLength: Int = 256
    private let convHistL: UnsafeMutablePointer<Float>
    private let convHistR: UnsafeMutablePointer<Float>
    private var convWriteIdx: Int = 0

    // Binaural Headphone Spatializer (ITD delay + contralateral head-shadow + distance air absorption)
    private let itdCap = 256
    private let itdBufL: UnsafeMutablePointer<Double>
    private let itdBufR: UnsafeMutablePointer<Double>
    private var itdWriteIdx: Int = 0
    private var headShadowL = MonoBiquad()
    private var headShadowR = MonoBiquad()
    private var airAbsorbL = MonoBiquad()
    private var airAbsorbR = MonoBiquad()

    // Active & smoothed parameters
    private var params = SpatialParameters.off
    private var smoothCoeff: Double = 0.002
    private var currentWet: Double = 0.0
    private var targetWet: Double = 0.0
    private var currentER: Double = 0.0
    private var targetER: Double = 0.0
    private var currentWidth: Double = 1.0
    private var targetWidth: Double = 1.0
    private var currentDamp: Double = 0.45
    private var targetDamp: Double = 0.45
    private var currentDiffusion: Double = 0.65
    private var targetDiffusion: Double = 0.65
    private var currentIntensity: Double = 0.55
    private var targetIntensity: Double = 0.55
    private var preDelaySamples: Int = 864
    private var combFeedbacksL: [Double] = [0.8, 0.8, 0.8, 0.8]
    private var combFeedbacksR: [Double] = [0.8, 0.8, 0.8, 0.8]
    private var itdSamples: Int = 12
    private var distanceGain: Double = 1.0

    public init(sampleRate: Double = 48000.0) {
        self.sampleRate = max(8000.0, sampleRate)
        self.preDelayL = UnsafeMutablePointer<Double>.allocate(capacity: preDelayCap)
        self.preDelayR = UnsafeMutablePointer<Double>.allocate(capacity: preDelayCap)
        self.preDelayL.initialize(repeating: 0.0, count: preDelayCap)
        self.preDelayR.initialize(repeating: 0.0, count: preDelayCap)

        self.irL = UnsafeMutablePointer<Float>.allocate(capacity: Self.maxIRLength)
        self.irR = UnsafeMutablePointer<Float>.allocate(capacity: Self.maxIRLength)
        self.irL.initialize(repeating: 0, count: Self.maxIRLength)
        self.irR.initialize(repeating: 0, count: Self.maxIRLength)

        self.convHistL = UnsafeMutablePointer<Float>.allocate(capacity: Self.maxIRLength * 2)
        self.convHistR = UnsafeMutablePointer<Float>.allocate(capacity: Self.maxIRLength * 2)
        self.convHistL.initialize(repeating: 0, count: Self.maxIRLength * 2)
        self.convHistR.initialize(repeating: 0, count: Self.maxIRLength * 2)

        self.itdBufL = UnsafeMutablePointer<Double>.allocate(capacity: itdCap)
        self.itdBufR = UnsafeMutablePointer<Double>.allocate(capacity: itdCap)
        self.itdBufL.initialize(repeating: 0.0, count: itdCap)
        self.itdBufR.initialize(repeating: 0.0, count: itdCap)

        // Allocate comb & all-pass buffers for up to 192 kHz
        for _ in 0..<4 {
            combsL.append(DampedCombFilter(capacity: 16384))
            combsR.append(DampedCombFilter(capacity: 16384))
        }
        for _ in 0..<2 {
            allPassL.append(AllPassDiffuser(capacity: 4096))
            allPassR.append(AllPassDiffuser(capacity: 4096))
        }

        generateSyntheticIR(decaySeconds: 1.5, damping: 0.45)
        reconfigureForSampleRate(self.sampleRate)
    }

    deinit {
        preDelayL.deallocate()
        preDelayR.deallocate()
        irL.deallocate()
        irR.deallocate()
        convHistL.deallocate()
        convHistR.deallocate()
        itdBufL.deallocate()
        itdBufR.deallocate()
        for c in combsL { c.deallocate() }
        for c in combsR { c.deallocate() }
        for a in allPassL { a.deallocate() }
        for a in allPassR { a.deallocate() }
    }

    public func reconfigureForSampleRate(_ rate: Double) {
        self.sampleRate = max(8000.0, rate)
        self.smoothCoeff = 1.0 - exp(-1.0 / (0.015 * self.sampleRate))
        for i in 0..<2 {
            allPassL[i].delaySamples = min(allPassL[i].capacity - 1, max(8, Int(baseAllPassMs[i] * 0.001 * self.sampleRate)))
            allPassR[i].delaySamples = min(allPassR[i].capacity - 1, max(8, Int((baseAllPassMs[i] + 0.48) * 0.001 * self.sampleRate)))
        }
        headShadowL.coeffs = BiquadCoefficients.lowPass(sampleRate: self.sampleRate, frequency: 2400.0, q: 0.7071)
        headShadowR.coeffs = BiquadCoefficients.lowPass(sampleRate: self.sampleRate, frequency: 2400.0, q: 0.7071)
        reset()
        applyParameters(params)
    }

    public func reset() {
        preDelayL.initialize(repeating: 0.0, count: preDelayCap)
        preDelayR.initialize(repeating: 0.0, count: preDelayCap)
        preDelayWriteIdx = 0
        convHistL.initialize(repeating: 0, count: Self.maxIRLength * 2)
        convHistR.initialize(repeating: 0, count: Self.maxIRLength * 2)
        convWriteIdx = 0
        itdBufL.initialize(repeating: 0.0, count: itdCap)
        itdBufR.initialize(repeating: 0.0, count: itdCap)
        itdWriteIdx = 0
        headShadowL.reset()
        headShadowR.reset()
        airAbsorbL.reset()
        airAbsorbR.reset()
        for i in 0..<combsL.count { combsL[i].reset(); combsR[i].reset() }
        for i in 0..<allPassL.count { allPassL[i].reset(); allPassR[i].reset() }
    }

    /// Loads custom stereo impulse response samples (called off the audio thread).
    public func loadImpulseResponse(left: [Float], right: [Float]) {
        let len = min(Self.maxIRLength, min(left.count, right.count))
        guard len > 0 else { return }
        // Normalize energy so convolution doesn't clip
        var energy: Float = 0
        for i in 0..<len {
            energy += left[i] * left[i] + right[i] * right[i]
        }
        let norm = 1.0 / max(1.0, sqrt(energy * 0.5))
        for i in 0..<len {
            irL[i] = left[i] * norm
            irR[i] = right[i] * norm
        }
        irLength = len
    }

    /// Generates an acoustically shaped exponentially-decaying stereo impulse response
    /// so Convolution mode works out-of-the-box even before loading an external WAV IR.
    public func generateSyntheticIR(decaySeconds: Float, damping: Float) {
        let len = Self.maxIRLength
        var state: UInt32 = 0x12345678
        func nextRand() -> Float {
            state = state &* 1664525 &+ 1013904223
            return Float(Int32(bitPattern: state)) / Float(Int32.max)
        }
        var lpL: Float = 0
        var lpR: Float = 0
        let alpha = max(0.05, 1.0 - damping * 0.85)
        var energy: Float = 0

        for i in 0..<len {
            let t = Float(i) / Float(len)
            let env = exp(-t * (6.9 / max(0.25, min(4.0, decaySeconds))))
            lpL += alpha * (nextRand() - lpL)
            lpR += alpha * (nextRand() - lpR)
            let sL = lpL * env
            let sR = lpR * env
            irL[i] = sL
            irR[i] = sR
            energy += sL * sL + sR * sR
        }
        let norm = 1.0 / max(1.0, sqrt(energy * 0.5))
        for i in 0..<len {
            irL[i] *= norm
            irR[i] *= norm
        }
        irLength = len
    }

    public func applyParameters(_ p: SpatialParameters) {
        let prevDecay = params.decayTimeSeconds
        let prevDamp = params.highFrequencyDamping
        self.params = p

        targetWet = p.isEnabled ? Double(max(0, min(1, p.wetDryMix))) : 0.0
        targetER = Double(max(0, min(1, p.earlyReflectionIntensity)))
        targetWidth = Double(max(0, min(2, p.stereoWidth)))
        targetDamp = Double(max(0.02, min(0.95, p.highFrequencyDamping)))
        targetDiffusion = 0.25 + Double(max(0, min(1, p.diffusion))) * 0.47
        targetIntensity = Double(max(0, min(1, p.reverbIntensity)))

        let sizeScale = 0.55 + Double(max(0, min(1, p.roomSize))) * 0.95
        preDelaySamples = min(preDelayCap - 1024, max(1, Int(Double(max(0, min(150, p.preDelayMs))) * 0.001 * sampleRate)))

        let rt60 = Double(max(0.15, min(12.0, p.decayTimeSeconds)))
        for i in 0..<4 {
            let dL = min(combsL[i].capacity - 1, max(32, Int(baseCombMs[i] * sizeScale * 0.001 * sampleRate)))
            let dR = min(combsR[i].capacity - 1, max(32, Int((baseCombMs[i] + stereoSpreadMs) * sizeScale * 0.001 * sampleRate)))
            combsL[i].delaySamples = dL
            combsR[i].delaySamples = dR

            let secL = Double(dL) / sampleRate
            let secR = Double(dR) / sampleRate
            combFeedbacksL[i] = min(0.985, pow(10.0, -3.0 * secL / rt60))
            combFeedbacksR[i] = min(0.985, pow(10.0, -3.0 * secR / rt60))
        }

        // Binaural ITD (Woodworth spherical head model: r = 0.0875m, c = 343 m/s)
        let thetaRad = Double(max(15, min(90, p.speakerSpreadDegrees))) * Double.pi / 180.0
        let itdSec = (0.0875 / 343.0) * (sin(thetaRad) + thetaRad)
        itdSamples = min(itdCap - 2, max(1, Int(itdSec * sampleRate)))

        // Distance air absorption & attenuation
        let dist = Double(max(0.5, min(15.0, p.distanceMeters)))
        let airCutoff = max(2500.0, 18000.0 - (dist - 0.5) * 950.0)
        airAbsorbL.coeffs = BiquadCoefficients.lowPass(sampleRate: sampleRate, frequency: airCutoff, q: 0.7071)
        airAbsorbR.coeffs = BiquadCoefficients.lowPass(sampleRate: sampleRate, frequency: airCutoff, q: 0.7071)
        distanceGain = 1.0 / (1.0 + 0.06 * max(0.0, dist - 1.0))

        if p.mode == .convolution && p.irFilePath == nil && (abs(prevDecay - p.decayTimeSeconds) > 0.05 || abs(prevDamp - p.highFrequencyDamping) > 0.05) {
            generateSyntheticIR(decaySeconds: p.decayTimeSeconds, damping: p.highFrequencyDamping)
        }
    }

    /// Real-time-safe stereo processing (zero allocations, zero locks).
    @inline(__always)
    public func processSample(left dryL: Double, right dryR: Double) -> (Double, Double) {
        currentWet += (targetWet - currentWet) * smoothCoeff
        if currentWet < 0.0001 && targetWet == 0.0 && !params.binauralEnabled {
            return (dryL, dryR)
        }

        currentER += (targetER - currentER) * smoothCoeff
        currentWidth += (targetWidth - currentWidth) * smoothCoeff
        currentDamp += (targetDamp - currentDamp) * smoothCoeff
        currentDiffusion += (targetDiffusion - currentDiffusion) * smoothCoeff
        currentIntensity += (targetIntensity - currentIntensity) * smoothCoeff

        // Optional Binaural Headphone Spatialization (ITD + Head-Shadow ILD + Distance)
        var srcL = dryL
        var srcR = dryR
        if params.binauralEnabled {
            itdBufL[itdWriteIdx] = dryL
            itdBufR[itdWriteIdx] = dryR
            var itdRead = itdWriteIdx - itdSamples
            if itdRead < 0 { itdRead += itdCap }
            itdWriteIdx += 1
            if itdWriteIdx >= itdCap { itdWriteIdx = 0 }

            let crossL = headShadowL.process(itdBufR[itdRead]) * 0.28
            let crossR = headShadowR.process(itdBufL[itdRead]) * 0.28
            srcL = airAbsorbL.process(dryL * 0.88 + crossL) * distanceGain
            srcR = airAbsorbR.process(dryR * 0.88 + crossR) * distanceGain
        }

        if currentWet < 0.0001 && targetWet == 0.0 {
            return (srcL, srcR)
        }

        // Write into pre-delay / ER ring buffer
        preDelayL[preDelayWriteIdx] = srcL
        preDelayR[preDelayWriteIdx] = srcR

        var pdRead = preDelayWriteIdx - preDelaySamples
        if pdRead < 0 { pdRead += preDelayCap }
        let pdL = preDelayL[pdRead]
        let pdR = preDelayR[pdRead]

        // 1. Early Reflections (6 stereo taps scaled by roomSize)
        var erL = 0.0
        var erR = 0.0
        if currentER > 0.001 {
            let sizeScale = 0.5 + Double(params.roomSize) * 1.0
            for t in 0..<6 {
                let offset = max(1, Int(erTapMs[t] * sizeScale * 0.001 * sampleRate))
                var rIdx = preDelayWriteIdx - offset
                if rIdx < 0 { rIdx += preDelayCap }
                erL += preDelayL[rIdx] * erTapGainsL[t]
                erR += preDelayR[rIdx] * erTapGainsR[t]
            }
            erL *= 0.28 * currentER
            erR *= 0.28 * currentER
        }

        preDelayWriteIdx += 1
        if preDelayWriteIdx >= preDelayCap { preDelayWriteIdx = 0 }

        // 2. Late Reverberation (Algorithmic or Convolution)
        var lateL = 0.0
        var lateR = 0.0

        if params.mode == .convolution {
            let idx = convWriteIdx
            convHistL[idx] = Float(pdL)
            convHistL[idx + Self.maxIRLength] = Float(pdL)
            convHistR[idx] = Float(pdR)
            convHistR[idx + Self.maxIRLength] = Float(pdR)

            var dotL: Float = 0
            var dotR: Float = 0
            let start = idx + Self.maxIRLength - irLength + 1
            vDSP_dotpr(convHistL.advanced(by: start), 1, irL, 1, &dotL, vDSP_Length(irLength))
            vDSP_dotpr(convHistR.advanced(by: start), 1, irR, 1, &dotR, vDSP_Length(irLength))
            lateL = Double(dotL) * currentIntensity
            lateR = Double(dotR) * currentIntensity

            convWriteIdx += 1
            if convWriteIdx >= Self.maxIRLength { convWriteIdx = 0 }
        } else {
            let monoIn = (pdL + pdR) * 0.5 * 0.25
            let damp1 = currentDamp
            let damp2 = 1.0 - damp1
            for i in 0..<4 {
                lateL += combsL[i].process(monoIn, feedback: combFeedbacksL[i], damp1: damp1, damp2: damp2)
                lateR += combsR[i].process(monoIn, feedback: combFeedbacksR[i], damp1: damp1, damp2: damp2)
            }
            for i in 0..<2 {
                lateL = allPassL[i].process(lateL, feedback: currentDiffusion)
                lateR = allPassR[i].process(lateR, feedback: currentDiffusion)
            }
            lateL *= currentIntensity
            lateR *= currentIntensity
        }

        // Combine ER + Late and apply stereo width
        var wetL = erL + lateL
        var wetR = erR + lateR
        let mid = 0.5 * (wetL + wetR)
        let side = 0.5 * (wetL - wetR) * currentWidth
        wetL = mid + side
        wetR = mid - side

        let outL = srcL * (1.0 - currentWet) + wetL * currentWet
        let outR = srcR * (1.0 - currentWet) + wetR * currentWet
        return (outL, outR)
    }
}
