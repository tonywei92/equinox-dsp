import Foundation
import EquinoxDSP

/// Represents a named EQ + Effects preset.
public struct EQPreset: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public let isBuiltIn: Bool
    public var parameters: DSPParameters

    public init(id: UUID = UUID(), name: String, isBuiltIn: Bool, parameters: DSPParameters) {
        self.id = id
        self.name = name
        self.isBuiltIn = isBuiltIn
        self.parameters = parameters
    }
}

/// Versioned persistence container for Equinox settings and user presets.
public struct EquinoxConfigFile: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var selectedPresetID: UUID
    public var activeParameters: DSPParameters
    public var userPresets: [EQPreset]
    public var userEnvironments: [EnvironmentProfile]?
    public var selectedEnvironmentID: UUID?
    public var selectedOutputDeviceUID: String?
    public var startMinimized: Bool
    public var showMenuBarMeter: Bool

    public init(
        schemaVersion: Int = EquinoxConfigFile.currentSchemaVersion,
        selectedPresetID: UUID = BuiltInPresets.flat.id,
        activeParameters: DSPParameters = .flat,
        userPresets: [EQPreset] = [],
        userEnvironments: [EnvironmentProfile] = [],
        selectedEnvironmentID: UUID? = nil,
        selectedOutputDeviceUID: String? = nil,
        startMinimized: Bool = true,
        showMenuBarMeter: Bool = true
    ) {
        self.schemaVersion = schemaVersion
        self.selectedPresetID = selectedPresetID
        self.activeParameters = activeParameters
        self.userPresets = userPresets
        self.userEnvironments = userEnvironments
        self.selectedEnvironmentID = selectedEnvironmentID
        self.selectedOutputDeviceUID = selectedOutputDeviceUID
        self.startMinimized = startMinimized
        self.showMenuBarMeter = showMenuBarMeter
    }
}

/// 19 acoustically tuned built-in presets. Never overwritten by user modifications.
/// Bands: [31, 62, 125, 250, 500, 1k, 2k, 4k, 8k, 16k] Hz
public enum BuiltInPresets {
    private static func make(
        uuid: String,
        name: String,
        preamp: Float = 0,
        bands: [Float],
        configure: ((inout DSPParameters) -> Void)? = nil
    ) -> EQPreset {
        var params = DSPParameters(isEnabled: true, preampDB: preamp, bandGainsDB: bands)
        configure?(&params)
        return EQPreset(id: UUID(uuidString: uuid)!, name: name, isBuiltIn: true, parameters: params)
    }

    public static let flat = make(
        uuid: "10000000-0000-0000-0000-000000000001",
        name: "Flat",
        bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    )

    public static let bassBoost = make(
        uuid: "10000000-0000-0000-0000-000000000002",
        name: "Bass Boost",
        preamp: -2.0,
        bands: [5.5, 5.0, 3.5, 1.5, 0.0, 0.0, 0.0, 0.5, 0.5, 0.0]
    ) { $0.bassBoostEnabled = true; $0.bassBoostAmount = 0.35 }

    public static let deepBass = make(
        uuid: "10000000-0000-0000-0000-000000000003",
        name: "Deep Bass",
        preamp: -3.5,
        bands: [7.5, 6.5, 4.0, 1.0, -0.5, -0.5, 0.0, 0.5, 1.0, 0.5]
    ) { $0.bassBoostEnabled = true; $0.bassBoostAmount = 0.55 }

    public static let vocal = make(
        uuid: "10000000-0000-0000-0000-000000000004",
        name: "Vocal",
        preamp: -1.0,
        bands: [-2.0, -1.5, -0.5, 1.0, 2.5, 3.5, 3.0, 2.0, 0.5, -0.5]
    )

    public static let podcast = make(
        uuid: "10000000-0000-0000-0000-000000000005",
        name: "Podcast",
        preamp: -1.0,
        bands: [-4.0, -2.5, -0.5, 1.5, 2.5, 3.0, 3.5, 2.0, -0.5, -2.0]
    ) { $0.compressorEnabled = true; $0.compressorThresholdDB = -20; $0.compressorRatio = 2.5; $0.compressorMakeupDB = 2.0 }

    public static let speechClarity = make(
        uuid: "10000000-0000-0000-0000-000000000006",
        name: "Speech Clarity",
        preamp: -1.0,
        bands: [-5.0, -3.5, -1.5, 0.5, 2.0, 3.5, 4.5, 3.5, 1.0, -1.0]
    ) { $0.clarityEnabled = true; $0.clarityAmount = 0.45 }

    public static let trebleBoost = make(
        uuid: "10000000-0000-0000-0000-000000000007",
        name: "Treble Boost",
        preamp: -2.0,
        bands: [0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 2.5, 4.0, 5.5, 6.0]
    )

    public static let classical = make(
        uuid: "10000000-0000-0000-0000-000000000008",
        name: "Classical",
        preamp: -1.0,
        bands: [2.0, 1.5, 0.5, 0.0, -0.5, -0.5, 0.5, 1.5, 2.5, 3.0]
    )

    public static let jazz = make(
        uuid: "10000000-0000-0000-0000-000000000009",
        name: "Jazz",
        preamp: -1.5,
        bands: [2.5, 2.0, 1.0, 1.5, -1.0, -1.0, 0.5, 1.5, 2.5, 2.0]
    )

    public static let rock = make(
        uuid: "10000000-0000-0000-0000-00000000000A",
        name: "Rock",
        preamp: -2.0,
        bands: [4.0, 3.0, 1.5, -0.5, -1.5, -0.5, 1.5, 3.0, 3.5, 3.0]
    )

    public static let pop = make(
        uuid: "10000000-0000-0000-0000-00000000000B",
        name: "Pop",
        preamp: -1.5,
        bands: [1.5, 2.5, 1.0, 0.0, -1.0, 0.5, 2.0, 2.5, 2.0, 1.5]
    )

    public static let electronic = make(
        uuid: "10000000-0000-0000-0000-00000000000C",
        name: "Electronic",
        preamp: -2.5,
        bands: [5.0, 4.5, 2.0, -1.0, -1.5, 0.5, 1.5, 3.0, 4.0, 4.5]
    )

    public static let hipHop = make(
        uuid: "10000000-0000-0000-0000-00000000000D",
        name: "Hip-Hop",
        preamp: -2.5,
        bands: [5.5, 5.0, 2.5, 0.5, -1.0, -0.5, 1.0, 1.5, 2.5, 2.0]
    )

    public static let acoustic = make(
        uuid: "10000000-0000-0000-0000-00000000000E",
        name: "Acoustic",
        preamp: -1.0,
        bands: [1.5, 1.0, 1.0, 0.5, 1.0, 1.5, 2.0, 2.0, 2.5, 1.5]
    )

    public static let rnb = make(
        uuid: "10000000-0000-0000-0000-00000000000F",
        name: "R&B",
        preamp: -2.0,
        bands: [4.5, 4.0, 2.0, 0.0, -1.0, 0.5, 1.5, 2.0, 2.5, 2.5]
    )

    public static let gaming = make(
        uuid: "10000000-0000-0000-0000-000000000010",
        name: "Gaming",
        preamp: -1.5,
        bands: [3.0, 2.5, 0.5, -1.0, -0.5, 1.0, 3.0, 4.0, 3.5, 2.0]
    ) { $0.virtualSurroundEnabled = true; $0.virtualSurroundAmount = 0.35 }

    public static let movie = make(
        uuid: "10000000-0000-0000-0000-000000000011",
        name: "Movie",
        preamp: -2.0,
        bands: [4.5, 3.5, 1.5, 0.0, 1.0, 2.0, 2.5, 2.0, 1.5, 1.0]
    ) { $0.virtualSurroundEnabled = true; $0.virtualSurroundAmount = 0.4 }

    public static let nightMode = make(
        uuid: "10000000-0000-0000-0000-000000000012",
        name: "Night Mode",
        preamp: -1.0,
        bands: [-3.5, -2.5, -1.0, 0.5, 1.5, 2.0, 1.5, 0.5, -1.0, -2.0]
    ) {
        $0.compressorEnabled = true
        $0.compressorThresholdDB = -24.0
        $0.compressorRatio = 4.0
        $0.compressorMakeupDB = 3.0
        $0.loudnessEnabled = true
        $0.loudnessAmount = 0.35
    }

    public static let headphoneOptimization = make(
        uuid: "10000000-0000-0000-0000-000000000013",
        name: "Headphone Optimization",
        preamp: -1.5,
        bands: [2.5, 2.0, 0.5, -0.5, 0.0, 0.5, 1.5, 2.0, 1.5, 1.0]
    ) { $0.crossfeedEnabled = true; $0.crossfeedAmount = 0.35 }

    public static let all: [EQPreset] = [
        flat,
        bassBoost,
        deepBass,
        vocal,
        podcast,
        speechClarity,
        trebleBoost,
        classical,
        jazz,
        rock,
        pop,
        electronic,
        hipHop,
        acoustic,
        rnb,
        gaming,
        movie,
        nightMode,
        headphoneOptimization
    ]
}
