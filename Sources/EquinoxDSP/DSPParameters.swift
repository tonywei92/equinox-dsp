import Foundation

/// Complete, serializable snapshot of all EQ and sound effect parameters.
public struct DSPParameters: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    public var preampDB: Float
    public var bandGainsDB: [Float] // 10 bands: 31 Hz .. 16 kHz, -12 ... +12 dB

    // Sound effects
    public var bassBoostEnabled: Bool
    public var bassBoostAmount: Float        // 0.0 ... 1.0

    public var virtualSurroundEnabled: Bool
    public var virtualSurroundAmount: Float  // 0.0 ... 1.0

    public var stereoWidthEnabled: Bool
    public var stereoWidth: Float            // 0.0 (mono) ... 1.0 (normal) ... 2.0 (wide)

    public var loudnessEnabled: Bool
    public var loudnessAmount: Float         // 0.0 ... 1.0

    public var clarityEnabled: Bool
    public var clarityAmount: Float          // 0.0 ... 1.0

    public var compressorEnabled: Bool
    public var compressorThresholdDB: Float  // -40.0 ... 0.0 dB
    public var compressorRatio: Float        // 1.0 ... 12.0
    public var compressorAttackMs: Float     // 1.0 ... 100.0 ms
    public var compressorReleaseMs: Float    // 20.0 ... 500.0 ms
    public var compressorMakeupDB: Float     // 0.0 ... 12.0 dB

    public var limiterEnabled: Bool
    public var limiterCeilingDB: Float       // -6.0 ... -0.1 dB

    public var crossfeedEnabled: Bool
    public var crossfeedAmount: Float        // 0.0 ... 1.0

    // 3D Spatial Audio & Environmental Reverb
    public var spatial: SpatialParameters

    public init(
        isEnabled: Bool = true,
        preampDB: Float = 0.0,
        bandGainsDB: [Float] = Array(repeating: 0.0, count: EQConstants.bandCount),
        bassBoostEnabled: Bool = false,
        bassBoostAmount: Float = 0.4,
        virtualSurroundEnabled: Bool = false,
        virtualSurroundAmount: Float = 0.4,
        stereoWidthEnabled: Bool = false,
        stereoWidth: Float = 1.0,
        loudnessEnabled: Bool = false,
        loudnessAmount: Float = 0.4,
        clarityEnabled: Bool = false,
        clarityAmount: Float = 0.4,
        compressorEnabled: Bool = false,
        compressorThresholdDB: Float = -18.0,
        compressorRatio: Float = 3.0,
        compressorAttackMs: Float = 10.0,
        compressorReleaseMs: Float = 120.0,
        compressorMakeupDB: Float = 2.0,
        limiterEnabled: Bool = true,
        limiterCeilingDB: Float = -0.3,
        crossfeedEnabled: Bool = false,
        crossfeedAmount: Float = 0.4,
        spatial: SpatialParameters = .off
    ) {
        self.isEnabled = isEnabled
        self.preampDB = preampDB
        self.bandGainsDB = Self.normalizedBands(bandGainsDB)
        self.bassBoostEnabled = bassBoostEnabled
        self.bassBoostAmount = bassBoostAmount
        self.virtualSurroundEnabled = virtualSurroundEnabled
        self.virtualSurroundAmount = virtualSurroundAmount
        self.stereoWidthEnabled = stereoWidthEnabled
        self.stereoWidth = stereoWidth
        self.loudnessEnabled = loudnessEnabled
        self.loudnessAmount = loudnessAmount
        self.clarityEnabled = clarityEnabled
        self.clarityAmount = clarityAmount
        self.compressorEnabled = compressorEnabled
        self.compressorThresholdDB = compressorThresholdDB
        self.compressorRatio = compressorRatio
        self.compressorAttackMs = compressorAttackMs
        self.compressorReleaseMs = compressorReleaseMs
        self.compressorMakeupDB = compressorMakeupDB
        self.limiterEnabled = limiterEnabled
        self.limiterCeilingDB = limiterCeilingDB
        self.crossfeedEnabled = crossfeedEnabled
        self.crossfeedAmount = crossfeedAmount
        self.spatial = spatial
    }

    public static let flat = DSPParameters()

    public static func normalizedBands(_ bands: [Float]) -> [Float] {
        var result = Array(repeating: Float(0), count: EQConstants.bandCount)
        for i in 0..<min(bands.count, EQConstants.bandCount) {
            result[i] = min(max(bands[i], EQConstants.minGainDB), EQConstants.maxGainDB)
        }
        return result
    }

    /// Computes exact combined EQ magnitude response (in dB) at a given frequency.
    public func eqResponseDB(at frequency: Double, sampleRate: Double = 48000) -> Double {
        var totalMag = pow(10.0, Double(preampDB) / 20.0)
        for i in 0..<EQConstants.bandCount {
            let gain = Double(bandGainsDB[i])
            if abs(gain) > 0.001 {
                let c = BiquadCoefficients.peaking(
                    sampleRate: sampleRate,
                    frequency: EQConstants.bandFrequencies[i],
                    q: EQConstants.defaultQ,
                    gainDB: gain
                )
                totalMag *= c.magnitudeResponse(at: frequency, sampleRate: sampleRate)
            }
        }
        return 20.0 * log10(max(totalMag, 1e-6))
    }
}
