import Foundation
import EquinoxDSP

/// Named 3D Spatial Audio & Environmental Profile.
public struct EnvironmentProfile: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var category: String
    public var summary: String
    public let isBuiltIn: Bool
    public var parameters: SpatialParameters

    public init(
        id: UUID = UUID(),
        name: String,
        category: String = "Custom",
        summary: String = "User-defined acoustic environment",
        isBuiltIn: Bool,
        parameters: SpatialParameters
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.summary = summary
        self.isBuiltIn = isBuiltIn
        self.parameters = parameters
    }
}

/// 20 acoustically tuned environmental audio presets.
public enum BuiltInEnvironments {
    private static func make(
        uuid: String,
        name: String,
        category: String,
        summary: String,
        roomSize: Float,
        intensity: Float,
        decay: Float,
        wet: Float,
        width: Float,
        er: Float,
        preDelay: Float,
        damping: Float,
        diffusion: Float,
        distance: Float = 2.5
    ) -> EnvironmentProfile {
        EnvironmentProfile(
            id: UUID(uuidString: uuid)!,
            name: name,
            category: category,
            summary: summary,
            isBuiltIn: true,
            parameters: SpatialParameters(
                isEnabled: true,
                mode: .algorithmic,
                roomSize: roomSize,
                reverbIntensity: intensity,
                decayTimeSeconds: decay,
                wetDryMix: wet,
                stereoWidth: width,
                earlyReflectionIntensity: er,
                preDelayMs: preDelay,
                highFrequencyDamping: damping,
                diffusion: diffusion,
                binauralEnabled: false,
                speakerSpreadDegrees: 35,
                distanceMeters: distance
            )
        )
    }

    public static let all: [EnvironmentProfile] = [
        make(uuid: "20000000-0000-0000-0000-000000000001", name: "Cathedral", category: "Sacred & Grand", summary: "Soaring stone vault with lush, long reverberation tail", roomSize: 0.96, intensity: 0.85, decay: 6.2, wet: 0.44, width: 1.45, er: 0.50, preDelay: 42, damping: 0.35, diffusion: 0.85, distance: 6.5),
        make(uuid: "20000000-0000-0000-0000-000000000002", name: "Church", category: "Sacred & Grand", summary: "Warm timber and stone sanctuary with rich midrange bloom", roomSize: 0.82, intensity: 0.72, decay: 3.8, wet: 0.36, width: 1.30, er: 0.55, preDelay: 28, damping: 0.42, diffusion: 0.78, distance: 4.5),
        make(uuid: "20000000-0000-0000-0000-000000000003", name: "Concert Hall", category: "Performance", summary: "Balanced symphonic hall with clear early reflections and smooth decay", roomSize: 0.88, intensity: 0.75, decay: 2.6, wet: 0.34, width: 1.40, er: 0.62, preDelay: 32, damping: 0.38, diffusion: 0.82, distance: 5.0),
        make(uuid: "20000000-0000-0000-0000-000000000004", name: "Opera House", category: "Performance", summary: "Intimate tiered velvet theater with crisp vocal projection", roomSize: 0.78, intensity: 0.65, decay: 1.9, wet: 0.28, width: 1.28, er: 0.65, preDelay: 24, damping: 0.48, diffusion: 0.75, distance: 4.0),
        make(uuid: "20000000-0000-0000-0000-000000000005", name: "Auditorium", category: "Performance", summary: "Controlled medium-large hall optimized for clarity and warmth", roomSize: 0.72, intensity: 0.60, decay: 1.6, wet: 0.25, width: 1.20, er: 0.58, preDelay: 20, damping: 0.50, diffusion: 0.72, distance: 3.5),
        make(uuid: "20000000-0000-0000-0000-000000000006", name: "Stadium", category: "Open & Massive", summary: "Expansive open-air stadium with distinct slap-back pre-delay", roomSize: 1.00, intensity: 0.80, decay: 4.5, wet: 0.38, width: 1.65, er: 0.45, preDelay: 78, damping: 0.52, diffusion: 0.62, distance: 9.0),
        make(uuid: "20000000-0000-0000-0000-000000000007", name: "Arena", category: "Open & Massive", summary: "Enclosed sports and concert arena with powerful low-mid energy", roomSize: 0.92, intensity: 0.78, decay: 3.6, wet: 0.36, width: 1.50, er: 0.52, preDelay: 55, damping: 0.45, diffusion: 0.70, distance: 7.5),
        make(uuid: "20000000-0000-0000-0000-000000000008", name: "Large Room", category: "Rooms", summary: "Spacious wooden room with natural ambience and open air", roomSize: 0.62, intensity: 0.55, decay: 1.35, wet: 0.24, width: 1.18, er: 0.60, preDelay: 16, damping: 0.48, diffusion: 0.68, distance: 2.8),
        make(uuid: "20000000-0000-0000-0000-000000000009", name: "Small Room", category: "Rooms", summary: "Tight, cozy room with immediate early reflections", roomSize: 0.28, intensity: 0.42, decay: 0.55, wet: 0.18, width: 1.05, er: 0.70, preDelay: 6, damping: 0.55, diffusion: 0.58, distance: 1.5),
        make(uuid: "20000000-0000-0000-0000-00000000000A", name: "Living Room", category: "Rooms", summary: "Warm domestic acoustics with soft furniture absorption", roomSize: 0.40, intensity: 0.45, decay: 0.75, wet: 0.20, width: 1.10, er: 0.65, preDelay: 9, damping: 0.62, diffusion: 0.60, distance: 2.0),
        make(uuid: "20000000-0000-0000-0000-00000000000B", name: "Studio", category: "Rooms", summary: "Acoustically treated control room with subtle, ultra-clean depth", roomSize: 0.22, intensity: 0.32, decay: 0.38, wet: 0.14, width: 1.04, er: 0.50, preDelay: 4, damping: 0.68, diffusion: 0.65, distance: 1.2),
        make(uuid: "20000000-0000-0000-0000-00000000000C", name: "Bathroom", category: "Rooms", summary: "Bright tiled surfaces with lively, metallic short reflections", roomSize: 0.26, intensity: 0.70, decay: 0.95, wet: 0.34, width: 1.12, er: 0.85, preDelay: 4, damping: 0.12, diffusion: 0.45, distance: 1.4),
        make(uuid: "20000000-0000-0000-0000-00000000000D", name: "Cave", category: "Natural & Outdoor", summary: "Deep subterranean cavern with dark, resonant echoes", roomSize: 0.94, intensity: 0.88, decay: 5.4, wet: 0.48, width: 1.50, er: 0.68, preDelay: 48, damping: 0.58, diffusion: 0.60, distance: 6.0),
        make(uuid: "20000000-0000-0000-0000-00000000000E", name: "Canyon", category: "Natural & Outdoor", summary: "Wide rocky gorge with long pre-delay and open reflection decay", roomSize: 0.98, intensity: 0.82, decay: 4.8, wet: 0.42, width: 1.75, er: 0.55, preDelay: 95, damping: 0.40, diffusion: 0.48, distance: 10.0),
        make(uuid: "20000000-0000-0000-0000-00000000000F", name: "Tunnel", category: "Natural & Outdoor", summary: "Long cylindrical concrete echo with dense reflective flutter", roomSize: 0.76, intensity: 0.84, decay: 3.9, wet: 0.45, width: 1.15, er: 0.82, preDelay: 34, damping: 0.24, diffusion: 0.52, distance: 5.5),
        make(uuid: "20000000-0000-0000-0000-000000000010", name: "Forest", category: "Natural & Outdoor", summary: "Softly diffused outdoor canopy with rapid high-frequency absorption", roomSize: 0.68, intensity: 0.48, decay: 1.25, wet: 0.26, width: 1.55, er: 0.35, preDelay: 22, damping: 0.78, diffusion: 0.88, distance: 4.5),
        make(uuid: "20000000-0000-0000-0000-000000000011", name: "Underwater", category: "Creative & Surreal", summary: "Submerged, heavily damped low-pass resonance with fluid diffusion", roomSize: 0.70, intensity: 0.80, decay: 2.8, wet: 0.55, width: 1.35, er: 0.30, preDelay: 14, damping: 0.92, diffusion: 0.92, distance: 6.0),
        make(uuid: "20000000-0000-0000-0000-000000000012", name: "Space", category: "Creative & Surreal", summary: "Infinite cosmic expanse with shimmering, ultra-long decay", roomSize: 1.00, intensity: 0.92, decay: 10.5, wet: 0.52, width: 1.85, er: 0.25, preDelay: 65, damping: 0.18, diffusion: 0.96, distance: 12.0),
        make(uuid: "20000000-0000-0000-0000-000000000013", name: "Vintage Theater", category: "Creative & Surreal", summary: "Classic cinema room with warm analog high-frequency rolloff", roomSize: 0.66, intensity: 0.58, decay: 1.45, wet: 0.28, width: 1.22, er: 0.60, preDelay: 18, damping: 0.70, diffusion: 0.72, distance: 3.8),
        make(uuid: "20000000-0000-0000-0000-000000000014", name: "Dream", category: "Creative & Surreal", summary: "Ethereal, enveloping ambient cloud with wide stereo bloom", roomSize: 0.94, intensity: 0.88, decay: 7.5, wet: 0.50, width: 1.75, er: 0.40, preDelay: 46, damping: 0.32, diffusion: 0.95, distance: 7.0)
    ]
}
