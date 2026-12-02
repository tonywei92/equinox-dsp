import Foundation

public enum SpatialEngineMode: String, Codable, CaseIterable, Sendable {
    case algorithmic = "Algorithmic"
    case convolution = "Convolution (IR)"
}

/// Complete serializable parameter set for 3D Spatial Audio & Environmental Effects.
public struct SpatialParameters: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    public var mode: SpatialEngineMode

    // Stereo Environmental Reverb parameters
    public var roomSize: Float                // 0.0 ... 1.0
    public var reverbIntensity: Float         // 0.0 ... 1.0
    public var decayTimeSeconds: Float        // 0.15 ... 12.0 s
    public var wetDryMix: Float               // 0.0 ... 1.0
    public var stereoWidth: Float             // 0.0 ... 2.0
    public var earlyReflectionIntensity: Float // 0.0 ... 1.0
    public var preDelayMs: Float              // 0.0 ... 150.0 ms
    public var highFrequencyDamping: Float    // 0.0 ... 1.0
    public var diffusion: Float               // 0.0 ... 1.0
    public var irFilePath: String?

    // Binaural Headphone Spatialization (HRTF-inspired ITD/ILD + Distance)
    public var binauralEnabled: Bool
    public var speakerSpreadDegrees: Float    // 15.0 ... 90.0 deg
    public var distanceMeters: Float          // 0.5 ... 15.0 m

    public init(
        isEnabled: Bool = false,
        mode: SpatialEngineMode = .algorithmic,
        roomSize: Float = 0.55,
        reverbIntensity: Float = 0.55,
        decayTimeSeconds: Float = 1.8,
        wetDryMix: Float = 0.30,
        stereoWidth: Float = 1.15,
        earlyReflectionIntensity: Float = 0.45,
        preDelayMs: Float = 18.0,
        highFrequencyDamping: Float = 0.45,
        diffusion: Float = 0.65,
        irFilePath: String? = nil,
        binauralEnabled: Bool = false,
        speakerSpreadDegrees: Float = 35.0,
        distanceMeters: Float = 2.0
    ) {
        self.isEnabled = isEnabled
        self.mode = mode
        self.roomSize = roomSize
        self.reverbIntensity = reverbIntensity
        self.decayTimeSeconds = decayTimeSeconds
        self.wetDryMix = wetDryMix
        self.stereoWidth = stereoWidth
        self.earlyReflectionIntensity = earlyReflectionIntensity
        self.preDelayMs = preDelayMs
        self.highFrequencyDamping = highFrequencyDamping
        self.diffusion = diffusion
        self.irFilePath = irFilePath
        self.binauralEnabled = binauralEnabled
        self.speakerSpreadDegrees = speakerSpreadDegrees
        self.distanceMeters = distanceMeters
    }

    public static let off = SpatialParameters(isEnabled: false)
}
