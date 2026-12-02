import Foundation
import os

/// Real-time-safe stereo DSP processing chain.
/// Contains 10-band graphic EQ, preamp, bypass crossfade, and 8 audio effects.
/// Zero heap allocations and zero blocking locks on the audio thread.
public final class DSPChain: @unchecked Sendable {
    public private(set) var sampleRate: Double
    public let metering = MeteringBuffer()
    public var meteringEnabled: Bool = false

    // Lock-free-to-audio-thread parameter staging using os_unfair_lock_trylock.
    private var paramLock = os_unfair_lock_s()
    private var stagedParams = DSPParameters.flat
    private var stagedVersion: UInt64 = 0
    private var activeVersion: UInt64 = 0
    private var activeParams = DSPParameters.flat

    // Smoothed scalar parameters (per-sample exponential smoothing to avoid clicks)
    private var smoothCoeff: Double = 0.002
    private var currentBypassMix: Double = 1.0 // 1.0 = wet (enabled), 0.0 = dry (bypassed)
    private var targetBypassMix: Double = 1.0
    private var currentPreampGain: Double = 1.0
    private var targetPreampGain: Double = 1.0
    private var currentStereoWidth: Double = 1.0
    private var targetStereoWidth: Double = 1.0
    private var currentCrossfeedAmt: Double = 0.0
    private var targetCrossfeedAmt: Double = 0.0
    private var currentSurroundAmt: Double = 0.0
    private var targetSurroundAmt: Double = 0.0
    private var currentBassWarmth: Double = 0.0
    private var targetBassWarmth: Double = 0.0

    // 10-band Graphic EQ biquads (pre-allocated fixed array of 10)
    private var eqFilters: [StereoBiquad] = Array(repeating: StereoBiquad(), count: EQConstants.bandCount)
    private var activeBandIndices: [Int] = Array(repeating: 0, count: EQConstants.bandCount)
    private var activeBandCount: Int = 0
    private var silentBlockCounter: Int = 0

    // Effect filters
    private var bassBoostShelf = StereoBiquad()
    private var loudnessLowShelf = StereoBiquad()
    private var loudnessHighShelf = StereoBiquad()
    private var clarityPresence = StereoBiquad()
    private var clarityAir = StereoBiquad()
    private var crossfeedLowPassL = MonoBiquad()
    private var crossfeedLowPassR = MonoBiquad()

    // Virtual Surround: pre-allocated Haas delay line (up to 40ms @ 192kHz = 8192 samples)
    private let surroundDelayCapacity = 8192
    private let surroundDelayL: UnsafeMutablePointer<Double>
    private let surroundDelayR: UnsafeMutablePointer<Double>
    private var surroundDelayWriteIdx: Int = 0
    private var surroundDelaySamples: Int = 576 // ~12ms @ 48kHz
    private var surroundAllPassL = MonoBiquad()
    private var surroundAllPassR = MonoBiquad()

    // Compressor state
    private var compEnvelope: Double = 0.0
    private var compAttackCoeff: Double = 0.0
    private var compReleaseCoeff: Double = 0.0
    private var compThresholdLin: Double = 0.125
    private var compRatio: Double = 3.0
    private var compMakeupLin: Double = 1.0

    // Limiter state
    private var limiterGain: Double = 1.0
    private var limiterReleaseCoeff: Double = 0.0
    private var limiterCeilingLin: Double = 0.966

    // 3D Spatial Audio & Environmental Reverb
    public let environmentalReverb: EnvironmentalReverb

    // Pre-allocated scratch buffers for interleaved stereo IOProc (zero allocations)
    private let scratchCapacity = 1024
    private let scratchLeft: UnsafeMutablePointer<Float>
    private let scratchRight: UnsafeMutablePointer<Float>

    public init(sampleRate: Double = 48000.0) {
        self.sampleRate = max(8000.0, sampleRate)
        self.surroundDelayL = UnsafeMutablePointer<Double>.allocate(capacity: surroundDelayCapacity)
        self.surroundDelayR = UnsafeMutablePointer<Double>.allocate(capacity: surroundDelayCapacity)
        self.surroundDelayL.initialize(repeating: 0.0, count: surroundDelayCapacity)
        self.surroundDelayR.initialize(repeating: 0.0, count: surroundDelayCapacity)
        self.scratchLeft = UnsafeMutablePointer<Float>.allocate(capacity: scratchCapacity)
        self.scratchRight = UnsafeMutablePointer<Float>.allocate(capacity: scratchCapacity)
        self.scratchLeft.initialize(repeating: 0, count: scratchCapacity)
        self.scratchRight.initialize(repeating: 0, count: scratchCapacity)
        self.environmentalReverb = EnvironmentalReverb(sampleRate: self.sampleRate)
        reconfigureForSampleRate(self.sampleRate)
        applyParameters(stagedParams)
    }

    deinit {
        surroundDelayL.deallocate()
        surroundDelayR.deallocate()
        scratchLeft.deallocate()
        scratchRight.deallocate()
    }

    /// Thread-safe parameter update called from UI / control thread.
    public func updateParameters(_ params: DSPParameters) {
        os_unfair_lock_lock(&paramLock)
        stagedParams = params
        stagedVersion &+= 1
        os_unfair_lock_unlock(&paramLock)
    }

    /// Reconfigure sample rate (call when audio engine is stopped or during device rebuild).
    public func reconfigureForSampleRate(_ newRate: Double) {
        let rate = max(8000.0, newRate)
        self.sampleRate = rate
        // ~10ms smoothing time constant
        self.smoothCoeff = 1.0 - exp(-1.0 / (0.010 * rate))
        self.surroundDelaySamples = min(surroundDelayCapacity - 2, max(1, Int(0.012 * rate)))
        self.limiterReleaseCoeff = exp(-1.0 / (0.050 * rate))

        crossfeedLowPassL.coeffs = BiquadCoefficients.lowPass(sampleRate: rate, frequency: 700.0, q: 0.7071)
        crossfeedLowPassR.coeffs = BiquadCoefficients.lowPass(sampleRate: rate, frequency: 700.0, q: 0.7071)
        surroundAllPassL.coeffs = BiquadCoefficients.allPass(sampleRate: rate, frequency: 650.0, q: 0.7071)
        surroundAllPassR.coeffs = BiquadCoefficients.allPass(sampleRate: rate, frequency: 1450.0, q: 0.7071)
        environmentalReverb.reconfigureForSampleRate(rate)

        resetStates()
        applyParameters(activeParams)
    }

    public func resetStates() {
        for i in 0..<EQConstants.bandCount {
            eqFilters[i].reset()
        }
        bassBoostShelf.reset()
        loudnessLowShelf.reset()
        loudnessHighShelf.reset()
        clarityPresence.reset()
        clarityAir.reset()
        crossfeedLowPassL.reset()
        crossfeedLowPassR.reset()
        surroundAllPassL.reset()
        surroundAllPassR.reset()
        surroundDelayL.initialize(repeating: 0.0, count: surroundDelayCapacity)
        surroundDelayR.initialize(repeating: 0.0, count: surroundDelayCapacity)
        surroundDelayWriteIdx = 0
        compEnvelope = 0.0
        limiterGain = 1.0
        environmentalReverb.reset()
    }

    /// Non-blocking parameter sync on the audio thread.
    @inline(__always)
    private func syncParametersIfNeeded() {
        if os_unfair_lock_trylock(&paramLock) {
            if stagedVersion != activeVersion {
                activeParams = stagedParams
                activeVersion = stagedVersion
                os_unfair_lock_unlock(&paramLock)
                applyParameters(activeParams)
                return
            }
            os_unfair_lock_unlock(&paramLock)
        }
    }

    private func applyParameters(_ p: DSPParameters) {
        targetBypassMix = p.isEnabled ? 1.0 : 0.0
        targetPreampGain = pow(10.0, Double(p.preampDB) / 20.0)

        var count = 0
        for i in 0..<EQConstants.bandCount {
            let gainDB = Double(p.bandGainsDB[i])
            eqFilters[i].coeffs = BiquadCoefficients.peaking(
                sampleRate: sampleRate,
                frequency: EQConstants.bandFrequencies[i],
                q: EQConstants.defaultQ,
                gainDB: gainDB
            )
            if abs(gainDB) > 0.001 {
                activeBandIndices[count] = i
                count += 1
            }
        }
        activeBandCount = count

        // Bass Boost: up to +9 dB low-shelf at 80 Hz + subtle warmth
        let bassGain = p.bassBoostEnabled ? Double(p.bassBoostAmount) * 9.0 : 0.0
        bassBoostShelf.coeffs = BiquadCoefficients.lowShelf(sampleRate: sampleRate, frequency: 80.0, slope: 0.75, gainDB: bassGain)
        targetBassWarmth = p.bassBoostEnabled ? Double(p.bassBoostAmount) * 0.25 : 0.0

        // Loudness: Fletcher-Munson low + high contour
        let loudAmt = p.loudnessEnabled ? Double(p.loudnessAmount) : 0.0
        loudnessLowShelf.coeffs = BiquadCoefficients.lowShelf(sampleRate: sampleRate, frequency: 90.0, slope: 0.7, gainDB: loudAmt * 7.5)
        loudnessHighShelf.coeffs = BiquadCoefficients.highShelf(sampleRate: sampleRate, frequency: 10000.0, slope: 0.7, gainDB: loudAmt * 5.0)

        // Clarity: presence @ 3.5 kHz + air @ 10 kHz
        let clarAmt = p.clarityEnabled ? Double(p.clarityAmount) : 0.0
        clarityPresence.coeffs = BiquadCoefficients.peaking(sampleRate: sampleRate, frequency: 3500.0, q: 1.1, gainDB: clarAmt * 6.0)
        clarityAir.coeffs = BiquadCoefficients.highShelf(sampleRate: sampleRate, frequency: 10000.0, slope: 0.7, gainDB: clarAmt * 4.0)

        // Stereo Width
        targetStereoWidth = p.stereoWidthEnabled ? Double(max(0.0, min(2.0, p.stereoWidth))) : 1.0

        // Crossfeed
        targetCrossfeedAmt = p.crossfeedEnabled ? Double(max(0.0, min(1.0, p.crossfeedAmount))) * 0.45 : 0.0

        // Virtual Surround
        targetSurroundAmt = p.virtualSurroundEnabled ? Double(max(0.0, min(1.0, p.virtualSurroundAmount))) * 0.35 : 0.0

        // Compressor
        compThresholdLin = pow(10.0, Double(p.compressorThresholdDB) / 20.0)
        compRatio = max(1.0, Double(p.compressorRatio))
        compAttackCoeff = exp(-1.0 / (max(0.0005, Double(p.compressorAttackMs) * 0.001) * sampleRate))
        compReleaseCoeff = exp(-1.0 / (max(0.005, Double(p.compressorReleaseMs) * 0.001) * sampleRate))
        compMakeupLin = pow(10.0, Double(p.compressorMakeupDB) / 20.0)

        // Limiter
        limiterCeilingLin = pow(10.0, Double(min(-0.1, p.limiterCeilingDB)) / 20.0)

        // 3D Spatial Audio & Environmental Reverb
        environmentalReverb.applyParameters(p.spatial)
    }

    /// Process non-interleaved stereo Float32 buffers in-place.
    /// Real-time safe: zero allocations, zero blocking locks.
    public func processStereo(
        left: UnsafeMutablePointer<Float>,
        right: UnsafeMutablePointer<Float>,
        frameCount: Int
    ) {
        guard frameCount > 0 else { return }
        syncParametersIfNeeded()

        // Fast silence detection: if input is silent and tails have decayed, skip all DSP work (~0% idle CPU)
        var maxIn: Float = 0
        for i in stride(from: 0, to: frameCount, by: 4) {
            let a = abs(left[i])
            let b = abs(right[i])
            if a > maxIn { maxIn = a }
            if b > maxIn { maxIn = b }
        }
        if maxIn < 1e-7 {
            silentBlockCounter += 1
            // Allow ~2.5s of reverb tail to ring out before sleeping DSP
            if silentBlockCounter > 250 && !activeParams.spatial.isEnabled {
                return
            }
            if silentBlockCounter > 800 {
                return
            }
        } else {
            silentBlockCounter = 0
        }

        let compEnabled = activeParams.compressorEnabled
        let limEnabled = activeParams.limiterEnabled
        let bassEnabled = activeParams.bassBoostEnabled
        let loudEnabled = activeParams.loudnessEnabled
        let clarEnabled = activeParams.clarityEnabled
        let spatialActive = activeParams.spatial.isEnabled || activeParams.spatial.binauralEnabled
        let bandCount = activeBandCount

        let smooth = smoothCoeff
        let delayCap = surroundDelayCapacity
        let delayOff = surroundDelaySamples

        for i in 0..<frameCount {
            // Smooth scalar parameters
            currentBypassMix += (targetBypassMix - currentBypassMix) * smooth
            currentPreampGain += (targetPreampGain - currentPreampGain) * smooth
            currentStereoWidth += (targetStereoWidth - currentStereoWidth) * smooth
            currentCrossfeedAmt += (targetCrossfeedAmt - currentCrossfeedAmt) * smooth
            currentSurroundAmt += (targetSurroundAmt - currentSurroundAmt) * smooth
            currentBassWarmth += (targetBassWarmth - currentBassWarmth) * smooth

            let dryL = Double(left[i])
            let dryR = Double(right[i])

            // Fast path when fully bypassed
            if currentBypassMix < 0.0001 && targetBypassMix == 0.0 {
                continue
            }

            // 1. Preamp
            var l = dryL * currentPreampGain
            var r = dryR * currentPreampGain

            // 2. Active 10-Band Graphic EQ filters only (skips 0 dB bands)
            if bandCount > 0 {
                for k in 0..<bandCount {
                    let b = activeBandIndices[k]
                    (l, r) = eqFilters[b].process(left: l, right: r)
                }
            }

            // 3. Bass Boost (low-shelf + gentle harmonic warmth)
            if bassEnabled {
                (l, r) = bassBoostShelf.process(left: l, right: r)
                if currentBassWarmth > 0.001 {
                    let w = currentBassWarmth
                    l = l * (1.0 - w) + tanh(l * 1.4) * w
                    r = r * (1.0 - w) + tanh(r * 1.4) * w
                }
            }

            // 4. Loudness contour
            if loudEnabled {
                (l, r) = loudnessLowShelf.process(left: l, right: r)
                (l, r) = loudnessHighShelf.process(left: l, right: r)
            }

            // 5. Clarity
            if clarEnabled {
                (l, r) = clarityPresence.process(left: l, right: r)
                (l, r) = clarityAir.process(left: l, right: r)
            }

            // 6. Stereo Width (Mid/Side matrix)
            if abs(currentStereoWidth - 1.0) > 0.001 {
                let mid = 0.5 * (l + r)
                let side = 0.5 * (l - r) * currentStereoWidth
                l = mid + side
                r = mid - side
            }

            // 7. Crossfeed (BS2B-inspired contralateral low-pass feed)
            if currentCrossfeedAmt > 0.0005 {
                let lpL = crossfeedLowPassL.process(l)
                let lpR = crossfeedLowPassR.process(r)
                let cf = currentCrossfeedAmt
                let atten = 1.0 - cf * 0.3
                l = l * atten + lpR * cf
                r = r * atten + lpL * cf
            }

            // 8. Virtual Surround (Haas delay + complementary all-pass)
            if currentSurroundAmt > 0.0005 {
                surroundDelayL[surroundDelayWriteIdx] = l
                surroundDelayR[surroundDelayWriteIdx] = r
                var readIdx = surroundDelayWriteIdx - delayOff
                if readIdx < 0 { readIdx += delayCap }

                let delL = surroundAllPassL.process(surroundDelayL[readIdx])
                let delR = surroundAllPassR.process(surroundDelayR[readIdx])
                let amt = currentSurroundAmt
                // Cross-coupled opposite-phase spatial ambience
                l += (delR - delL * 0.35) * amt
                r += (delL - delR * 0.35) * amt

                surroundDelayWriteIdx += 1
                if surroundDelayWriteIdx >= delayCap { surroundDelayWriteIdx = 0 }
            }

            // 8b. 3D Spatial Audio & Environmental Reverb (only when enabled)
            if spatialActive {
                (l, r) = environmentalReverb.processSample(left: l, right: r)
            }

            // 9. Compressor (stereo-linked feed-forward)
            if compEnabled {
                let peak = max(abs(l), abs(r))
                if peak > compEnvelope {
                    compEnvelope = compAttackCoeff * compEnvelope + (1.0 - compAttackCoeff) * peak
                } else {
                    compEnvelope = compReleaseCoeff * compEnvelope + (1.0 - compReleaseCoeff) * peak
                }
                var gain = compMakeupLin
                if compEnvelope > compThresholdLin && compEnvelope > 1e-9 {
                    let overDB = 20.0 * log10(compEnvelope / compThresholdLin)
                    let reducedDB = overDB * (1.0 - 1.0 / compRatio)
                    gain *= pow(10.0, -reducedDB / 20.0)
                }
                l *= gain
                r *= gain
            }

            // 10. Brickwall Limiter (clipping prevention)
            if limEnabled {
                let peak = max(abs(l), abs(r))
                let targetGain = peak > limiterCeilingLin ? (limiterCeilingLin / max(peak, 1e-9)) : 1.0
                if targetGain < limiterGain {
                    // Instantaneous attack to prevent overshoot
                    limiterGain = targetGain
                } else {
                    limiterGain = limiterReleaseCoeff * limiterGain + (1.0 - limiterReleaseCoeff) * targetGain
                }
                l *= limiterGain
                r *= limiterGain
            }

            // Bypass crossfade & final NaN/clip safety
            let outL = dryL * (1.0 - currentBypassMix) + l * currentBypassMix
            let outR = dryR * (1.0 - currentBypassMix) + r * currentBypassMix

            left[i] = Float(max(-1.0, min(1.0, outL.isFinite ? outL : 0.0)))
            right[i] = Float(max(-1.0, min(1.0, outR.isFinite ? outR : 0.0)))
        }

        if meteringEnabled {
            metering.push(left: left, right: right, frameCount: frameCount)
        }
    }

    /// Process interleaved stereo Float32 buffer in-place (strictly zero allocations).
    public func processInterleavedStereo(
        buffer: UnsafeMutablePointer<Float>,
        frameCount: Int
    ) {
        guard frameCount > 0 else { return }
        var offset = 0
        while offset < frameCount {
            let count = min(scratchCapacity, frameCount - offset)
            for i in 0..<count {
                let idx = (offset + i) * 2
                scratchLeft[i] = buffer[idx]
                scratchRight[i] = buffer[idx + 1]
            }
            processStereo(left: scratchLeft, right: scratchRight, frameCount: count)
            for i in 0..<count {
                let idx = (offset + i) * 2
                buffer[idx] = scratchLeft[i]
                buffer[idx + 1] = scratchRight[i]
            }
            offset += count
        }
    }
}
