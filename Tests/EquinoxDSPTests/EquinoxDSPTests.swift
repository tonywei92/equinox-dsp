import XCTest
@testable import EquinoxDSP

final class EquinoxDSPTests: XCTestCase {
    private let sampleRate: Double = 48000.0

    private func makeSine(frequency: Double, amplitude: Float = 0.25, frames: Int = 9600) -> [Float] {
        (0..<frames).map { i in
            amplitude * Float(sin(2.0 * Double.pi * frequency * Double(i) / sampleRate))
        }
    }

    private func rmsDB(_ samples: [Float], skipInitial: Int = 2400) -> Double {
        let slice = samples.dropFirst(skipInitial)
        let meanSq = slice.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(slice.count)
        return 10.0 * log10(max(meanSq, 1e-12))
    }

    func testFlatEQUnityGain() {
        let dsp = DSPChain(sampleRate: sampleRate)
        dsp.updateParameters(.flat)

        var left = makeSine(frequency: 1000)
        var right = left
        let inputDB = rmsDB(left)

        dsp.processStereo(left: &left, right: &right, frameCount: left.count)
        let outputDB = rmsDB(left)

        XCTAssertEqual(outputDB, inputDB, accuracy: 0.05)
    }

    func testEQBandBoostAndCutAccuracy() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        // Band 5 is 1000 Hz
        params.bandGainsDB[5] = 6.0
        dsp.updateParameters(params)

        var left1k = makeSine(frequency: 1000, amplitude: 0.1)
        var right1k = left1k
        let in1k = rmsDB(left1k)
        dsp.processStereo(left: &left1k, right: &right1k, frameCount: left1k.count)
        let out1k = rmsDB(left1k)
        XCTAssertEqual(out1k - in1k, 6.0, accuracy: 0.35)

        // Cut -6 dB at 1 kHz
        params.bandGainsDB[5] = -6.0
        dsp.updateParameters(params)
        dsp.resetStates()

        var leftCut = makeSine(frequency: 1000, amplitude: 0.1)
        var rightCut = leftCut
        dsp.processStereo(left: &leftCut, right: &rightCut, frameCount: leftCut.count)
        let outCut = rmsDB(leftCut)
        XCTAssertEqual(outCut - in1k, -6.0, accuracy: 0.35)
    }

    func testMasterBypass() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.isEnabled = false
        params.preampDB = 12.0
        params.bandGainsDB = Array(repeating: 12.0, count: EQConstants.bandCount)
        dsp.updateParameters(params)

        var left = makeSine(frequency: 1000, amplitude: 0.2)
        var right = left
        let inputDB = rmsDB(left)

        dsp.processStereo(left: &left, right: &right, frameCount: left.count)
        let outputDB = rmsDB(left)
        XCTAssertEqual(outputDB, inputDB, accuracy: 0.1)
    }

    func testLimiterPreventsClipping() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.preampDB = 12.0
        params.limiterEnabled = true
        params.limiterCeilingDB = -1.0 // ~0.891 linear
        dsp.updateParameters(params)

        var left = makeSine(frequency: 440, amplitude: 0.8)
        var right = left
        dsp.processStereo(left: &left, right: &right, frameCount: left.count)

        let ceiling = Float(pow(10.0, -1.0 / 20.0)) + 0.01
        let maxPeak = left.dropFirst(1000).map { abs($0) }.max() ?? 0
        XCTAssertLessThanOrEqual(maxPeak, ceiling)
    }

    func testStereoWidthMonoCollapse() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.stereoWidthEnabled = true
        params.stereoWidth = 0.0
        dsp.updateParameters(params)

        var left = makeSine(frequency: 1000, amplitude: 0.4)
        var right = [Float](repeating: 0, count: left.count)
        dsp.processStereo(left: &left, right: &right, frameCount: left.count)

        // After smoothing settles, L and R should be identical
        for i in 4800..<left.count {
            XCTAssertEqual(left[i], right[i], accuracy: 1e-3)
        }
    }

    func testCrossfeedBleedsLowFrequencyToOppositeChannel() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.crossfeedEnabled = true
        params.crossfeedAmount = 0.8
        dsp.updateParameters(params)

        var left = makeSine(frequency: 200, amplitude: 0.4)
        var right = [Float](repeating: 0, count: left.count)
        dsp.processStereo(left: &left, right: &right, frameCount: left.count)

        let rightEnergy = rmsDB(right)
        XCTAssertGreaterThan(rightEnergy, -30.0, "Crossfeed should feed low-frequency content into opposite channel")
    }

    func testCompressorReducesLoudSignal() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.compressorEnabled = true
        params.compressorThresholdDB = -20.0
        params.compressorRatio = 4.0
        params.compressorMakeupDB = 0.0
        params.limiterEnabled = false
        dsp.updateParameters(params)

        var left = makeSine(frequency: 1000, amplitude: 0.5) // ~ -9 dBFS RMS
        var right = left
        let inDB = rmsDB(left)
        dsp.processStereo(left: &left, right: &right, frameCount: left.count)
        let outDB = rmsDB(left)

        XCTAssertLessThan(outDB, inDB - 3.0, "Compressor should attenuate signal above threshold")
    }

    func testBassBoostAndClarityEffects() {
        // Bass boost
        let dspBass = DSPChain(sampleRate: sampleRate)
        var bassParams = DSPParameters.flat
        bassParams.bassBoostEnabled = true
        bassParams.bassBoostAmount = 0.8
        dspBass.updateParameters(bassParams)

        var lowL = makeSine(frequency: 60, amplitude: 0.1)
        var lowR = lowL
        let lowIn = rmsDB(lowL)
        dspBass.processStereo(left: &lowL, right: &lowR, frameCount: lowL.count)
        XCTAssertGreaterThan(rmsDB(lowL) - lowIn, 3.0)

        // Clarity
        let dspClarity = DSPChain(sampleRate: sampleRate)
        var clarityParams = DSPParameters.flat
        clarityParams.clarityEnabled = true
        clarityParams.clarityAmount = 0.8
        dspClarity.updateParameters(clarityParams)

        var midL = makeSine(frequency: 3500, amplitude: 0.1)
        var midR = midL
        let midIn = rmsDB(midL)
        dspClarity.processStereo(left: &midL, right: &midR, frameCount: midL.count)
        XCTAssertGreaterThan(rmsDB(midL) - midIn, 2.5)
    }

    func testVirtualSurroundCreatesSpatialWidth() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.virtualSurroundEnabled = true
        params.virtualSurroundAmount = 0.8
        dsp.updateParameters(params)

        var left = makeSine(frequency: 1000, amplitude: 0.3)
        var right = left // mono input
        dsp.processStereo(left: &left, right: &right, frameCount: left.count)

        let diff = zip(left.dropFirst(4800), right.dropFirst(4800)).map { abs($0 - $1) }.max() ?? 0
        XCTAssertGreaterThan(diff, 0.01, "Virtual surround should introduce spatial L/R decorrelation")
    }

    func testAlgorithmicEnvironmentalReverbTail() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.spatial = SpatialParameters(
            isEnabled: true,
            mode: .algorithmic,
            roomSize: 0.9,
            reverbIntensity: 0.85,
            decayTimeSeconds: 3.5,
            wetDryMix: 0.5,
            stereoWidth: 1.3,
            earlyReflectionIntensity: 0.6,
            preDelayMs: 15.0,
            highFrequencyDamping: 0.35,
            diffusion: 0.8
        )
        dsp.updateParameters(params)

        // Short burst followed by silence
        let total = 24000
        var left = [Float](repeating: 0, count: total)
        var right = [Float](repeating: 0, count: total)
        for i in 0..<480 {
            left[i] = 0.6 * Float(sin(2.0 * Double.pi * 440.0 * Double(i) / sampleRate))
            right[i] = left[i]
        }

        dsp.processStereo(left: &left, right: &right, frameCount: total)
        // Measure tail energy well after input burst ended (e.g. 200ms–400ms)
        let tailSlice = Array(left[9600..<19200])
        let tailDB = rmsDB(tailSlice, skipInitial: 0)
        XCTAssertGreaterThan(tailDB, -55.0, "Algorithmic reverb should sustain a genuine decay tail")
    }

    func testConvolutionReverbProcessesImpulse() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.spatial = SpatialParameters(
            isEnabled: true,
            mode: .convolution,
            reverbIntensity: 0.9,
            decayTimeSeconds: 2.0,
            wetDryMix: 0.6,
            earlyReflectionIntensity: 0.0,
            preDelayMs: 5.0
        )
        dsp.updateParameters(params)

        let total = 4800
        var left = [Float](repeating: 0, count: total)
        var right = [Float](repeating: 0, count: total)
        left[1000] = 0.8
        right[1000] = 0.8

        dsp.processStereo(left: &left, right: &right, frameCount: total)
        let tailEnergy = left[1300..<2200].map { abs($0) }.max() ?? 0
        XCTAssertGreaterThan(tailEnergy, 0.005, "Convolution reverb should convolve impulse into wet tail")
    }

    func testBinauralHeadphoneSpatialization() {
        let dsp = DSPChain(sampleRate: sampleRate)
        var params = DSPParameters.flat
        params.spatial = SpatialParameters(
            isEnabled: false,
            binauralEnabled: true,
            speakerSpreadDegrees: 45.0,
            distanceMeters: 6.0
        )
        dsp.updateParameters(params)

        var left = makeSine(frequency: 1200, amplitude: 0.4)
        var right = [Float](repeating: 0, count: left.count)
        dsp.processStereo(left: &left, right: &right, frameCount: left.count)

        let crossEnergy = rmsDB(right)
        XCTAssertGreaterThan(crossEnergy, -35.0, "Binaural ITD/head-shadow should produce contralateral ear cues")
    }
}
