import Foundation
import EquinoxDSP

/// Manages built-in & user presets, versioned JSON persistence, and import/export.
@MainActor
public final class PresetStore: ObservableObject {
    public let builtInPresets: [EQPreset] = BuiltInPresets.all
    public let builtInEnvironments: [EnvironmentProfile] = BuiltInEnvironments.all

    @Published public private(set) var userPresets: [EQPreset] = []
    @Published public private(set) var userEnvironments: [EnvironmentProfile] = []
    @Published public var selectedPresetID: UUID = BuiltInPresets.flat.id
    @Published public var selectedEnvironmentID: UUID? = nil
    @Published public var activeParameters: DSPParameters = .flat
    @Published public var selectedOutputDeviceUID: String? = nil
    @Published public var startMinimized: Bool = true
    @Published public var showMenuBarMeter: Bool = true

    public let configURL: URL

    public var allPresets: [EQPreset] {
        builtInPresets + userPresets
    }

    public var selectedPreset: EQPreset? {
        allPresets.first(where: { $0.id == selectedPresetID })
    }

    public init(configURL: URL? = nil) {
        if let url = configURL {
            self.configURL = url
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let dir = appSupport.appendingPathComponent("Equinox", isDirectory: true)
            self.configURL = dir.appendingPathComponent("config.json")
        }
        load()
    }

    public var allEnvironments: [EnvironmentProfile] {
        builtInEnvironments + userEnvironments
    }

    public func selectEnvironment(_ env: EnvironmentProfile) {
        selectedEnvironmentID = env.id
        var next = env.parameters
        next.binauralEnabled = activeParameters.spatial.binauralEnabled
        next.speakerSpreadDegrees = activeParameters.spatial.speakerSpreadDegrees
        activeParameters.spatial = next
        save()
    }

    public func saveCurrentEnvironment(name: String) -> EnvironmentProfile {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Custom Space" : trimmed
        let profile = EnvironmentProfile(name: finalName, isBuiltIn: false, parameters: activeParameters.spatial)
        userEnvironments.append(profile)
        selectedEnvironmentID = profile.id
        save()
        return profile
    }

    public func deleteUserEnvironment(_ id: UUID) {
        userEnvironments.removeAll { $0.id == id && !$0.isBuiltIn }
        if selectedEnvironmentID == id {
            selectedEnvironmentID = nil
        }
        save()
    }

    public func selectPreset(_ preset: EQPreset) {
        let currentSpatial = activeParameters.spatial
        selectedPresetID = preset.id
        var next = preset.parameters
        // Preserve active 3D Spatial environment when switching EQ presets
        next.spatial = currentSpatial
        activeParameters = next
        save()
    }

    public func saveCurrentAsUserPreset(name: String) -> EQPreset {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Custom Preset" : trimmed
        let preset = EQPreset(name: finalName, isBuiltIn: false, parameters: activeParameters)
        userPresets.append(preset)
        selectedPresetID = preset.id
        save()
        return preset
    }

    public func updateUserPreset(_ id: UUID, parameters: DSPParameters) {
        guard let idx = userPresets.firstIndex(where: { $0.id == id && !$0.isBuiltIn }) else { return }
        userPresets[idx].parameters = parameters
        save()
    }

    public func renameUserPreset(_ id: UUID, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let idx = userPresets.firstIndex(where: { $0.id == id && !$0.isBuiltIn }) else { return }
        userPresets[idx].name = trimmed
        save()
    }

    public func duplicatePreset(_ preset: EQPreset) -> EQPreset {
        let copy = EQPreset(name: "\(preset.name) Copy", isBuiltIn: false, parameters: preset.parameters)
        userPresets.append(copy)
        selectedPresetID = copy.id
        activeParameters = copy.parameters
        save()
        return copy
    }

    public func deleteUserPreset(_ id: UUID) {
        guard let idx = userPresets.firstIndex(where: { $0.id == id && !$0.isBuiltIn }) else { return }
        userPresets.remove(at: idx)
        if selectedPresetID == id {
            selectedPresetID = BuiltInPresets.flat.id
            activeParameters = BuiltInPresets.flat.parameters
        }
        save()
    }

    /// Resets active parameters back to the currently selected preset's original values.
    public func resetCurrentPreset() {
        if let preset = selectedPreset {
            activeParameters = preset.parameters
            save()
        }
    }

    /// Resets all settings and user presets to factory defaults.
    public func resetAllConfiguration() {
        userPresets = []
        selectedPresetID = BuiltInPresets.flat.id
        activeParameters = .flat
        selectedOutputDeviceUID = nil
        startMinimized = true
        showMenuBarMeter = true
        save()
    }

    // MARK: - Import / Export

    public func exportPresets(_ presets: [EQPreset]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(presets)
    }

    public func importPresets(from data: Data) throws -> [EQPreset] {
        let decoder = JSONDecoder()
        let imported: [EQPreset]
        if let list = try? decoder.decode([EQPreset].self, from: data) {
            imported = list
        } else {
            let single = try decoder.decode(EQPreset.self, from: data)
            imported = [single]
        }

        // Always import as non-built-in user presets with fresh UUIDs to protect built-ins.
        let sanitized = imported.map { item in
            EQPreset(id: UUID(), name: item.name, isBuiltIn: false, parameters: item.parameters)
        }
        userPresets.append(contentsOf: sanitized)
        save()
        return sanitized
    }

    // MARK: - Persistence

    public func save() {
        let config = EquinoxConfigFile(
            schemaVersion: EquinoxConfigFile.currentSchemaVersion,
            selectedPresetID: selectedPresetID,
            activeParameters: activeParameters,
            userPresets: userPresets,
            userEnvironments: userEnvironments,
            selectedEnvironmentID: selectedEnvironmentID,
            selectedOutputDeviceUID: selectedOutputDeviceUID,
            startMinimized: startMinimized,
            showMenuBarMeter: showMenuBarMeter
        )
        do {
            let dir = configURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(config)
            try data.write(to: configURL, options: .atomic)
        } catch {
            // Non-fatal persistence error
        }
    }

    public func load() {
        guard let data = try? Data(contentsOf: configURL),
              let config = try? JSONDecoder().decode(EquinoxConfigFile.self, from: data) else {
            return
        }
        // Filter out any corrupted built-in flags in userPresets
        self.userPresets = config.userPresets.map {
            EQPreset(id: $0.id, name: $0.name, isBuiltIn: false, parameters: $0.parameters)
        }
        self.userEnvironments = (config.userEnvironments ?? []).map {
            EnvironmentProfile(id: $0.id, name: $0.name, category: $0.category, summary: $0.summary, isBuiltIn: false, parameters: $0.parameters)
        }
        self.selectedEnvironmentID = config.selectedEnvironmentID
        self.selectedPresetID = config.selectedPresetID
        self.activeParameters = config.activeParameters
        self.selectedOutputDeviceUID = config.selectedOutputDeviceUID
        self.startMinimized = config.startMinimized
        self.showMenuBarMeter = config.showMenuBarMeter
    }
}
