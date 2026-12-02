import XCTest
@testable import EquinoxCore
@testable import EquinoxDSP

@MainActor
final class EquinoxCoreTests: XCTestCase {
    private func makeTempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("equinox-test-\(UUID().uuidString)")
            .appendingPathComponent("config.json")
    }

    func testAll19BuiltInPresetsExistWithValidParameters() {
        XCTAssertEqual(BuiltInPresets.all.count, 19)
        let names = Set(BuiltInPresets.all.map(\.name))
        let required = [
            "Flat", "Bass Boost", "Deep Bass", "Vocal", "Podcast",
            "Speech Clarity", "Treble Boost", "Classical", "Jazz", "Rock",
            "Pop", "Electronic", "Hip-Hop", "Acoustic", "R&B",
            "Gaming", "Movie", "Night Mode", "Headphone Optimization"
        ]
        for req in required {
            XCTAssertTrue(names.contains(req), "Missing built-in preset: \(req)")
        }
        for preset in BuiltInPresets.all {
            XCTAssertTrue(preset.isBuiltIn)
            XCTAssertEqual(preset.parameters.bandGainsDB.count, 10)
        }
    }

    func testBuiltInPresetsCannotBeOverwrittenOrDeleted() {
        let store = PresetStore(configURL: makeTempURL())
        let bassID = BuiltInPresets.bassBoost.id
        let original = BuiltInPresets.bassBoost.parameters

        store.renameUserPreset(bassID, newName: "Hacked")
        store.deleteUserPreset(bassID)
        store.updateUserPreset(bassID, parameters: .flat)

        let found = store.allPresets.first(where: { $0.id == bassID })
        XCTAssertEqual(found?.name, "Bass Boost")
        XCTAssertEqual(found?.parameters, original)
    }

    func testUserPresetCRUDAndPersistence() {
        let url = makeTempURL()
        let store = PresetStore(configURL: url)

        var customParams = DSPParameters.flat
        customParams.bandGainsDB[0] = 4.5
        customParams.clarityEnabled = true
        store.activeParameters = customParams

        let created = store.saveCurrentAsUserPreset(name: "My Studio")
        XCTAssertFalse(created.isBuiltIn)
        XCTAssertEqual(store.userPresets.count, 1)

        store.renameUserPreset(created.id, newName: "My Mastering")
        XCTAssertEqual(store.userPresets.first?.name, "My Mastering")

        let dup = store.duplicatePreset(store.userPresets.first!)
        XCTAssertEqual(store.userPresets.count, 2)
        XCTAssertEqual(dup.name, "My Mastering Copy")

        // Reload from disk
        let reloaded = PresetStore(configURL: url)
        XCTAssertEqual(reloaded.userPresets.count, 2)
        XCTAssertEqual(reloaded.selectedPresetID, dup.id)
        XCTAssertEqual(reloaded.activeParameters.bandGainsDB[0], 4.5)

        reloaded.deleteUserPreset(dup.id)
        XCTAssertEqual(reloaded.userPresets.count, 1)
    }

    func testImportExportPresets() throws {
        let store = PresetStore(configURL: makeTempURL())
        let data = try store.exportPresets([BuiltInPresets.rock, BuiltInPresets.jazz])

        let imported = try store.importPresets(from: data)
        XCTAssertEqual(imported.count, 2)
        XCTAssertTrue(imported.allSatisfy { !$0.isBuiltIn })
        XCTAssertEqual(store.userPresets.count, 2)
    }

    func testAll20BuiltInEnvironmentsAndCustomProfiles() {
        XCTAssertEqual(BuiltInEnvironments.all.count, 20)
        let names = Set(BuiltInEnvironments.all.map(\.name))
        let required = [
            "Cathedral", "Church", "Concert Hall", "Opera House", "Auditorium",
            "Stadium", "Arena", "Large Room", "Small Room", "Living Room",
            "Studio", "Bathroom", "Cave", "Canyon", "Tunnel",
            "Forest", "Underwater", "Space", "Vintage Theater", "Dream"
        ]
        for req in required {
            XCTAssertTrue(names.contains(req), "Missing built-in environment: \(req)")
        }

        let url = makeTempURL()
        let store = PresetStore(configURL: url)
        store.selectEnvironment(BuiltInEnvironments.all[0])
        let custom = store.saveCurrentEnvironment(name: "My Hall")
        XCTAssertEqual(store.userEnvironments.count, 1)

        let reloaded = PresetStore(configURL: url)
        XCTAssertEqual(reloaded.userEnvironments.count, 1)
        XCTAssertEqual(reloaded.userEnvironments.first?.id, custom.id)
    }
}
