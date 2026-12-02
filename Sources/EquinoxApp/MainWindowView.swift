import SwiftUI
import UniformTypeIdentifiers
import EquinoxDSP
import EquinoxCore
import EquinoxAudio

enum MainTab: String, CaseIterable, Identifiable {
    case equalizer = "Equalizer"
    case effects = "Sound Effects"
    case spatial = "3D Spatial"
    case presets = "Presets"
    case settings = "Settings"
    case about = "About"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .equalizer: return "slider.vertical.3"
        case .effects: return "sparkles"
        case .spatial: return "cube.transparent.fill"
        case .presets: return "list.bullet.rectangle.portrait"
        case .settings: return "gearshape.fill"
        case .about: return "info.circle.fill"
        }
    }

    var badgeColor: Color {
        switch self {
        case .equalizer: return .blue
        case .effects: return .purple
        case .spatial: return .cyan
        case .presets: return .orange
        case .settings: return .gray
        case .about: return .teal
        }
    }
}

struct MainWindowView: View {
    @ObservedObject var appState: AppState
    @State private var selectedTab: MainTab = .equalizer
    @State private var showingSaveSheet = false
    @State private var newPresetName = ""
    @State private var renamingPreset: EQPreset? = nil
    @State private var renameText = ""
    @State private var importError: String? = nil
    @State private var showingSaveEnvSheet = false
    @State private var newEnvName = ""
    @State private var isPreviewingSpatial = false
    @State private var savedSpatialBeforePreview: SpatialParameters? = nil
    @State private var irLoadError: String? = nil

    var body: some View {
        NavigationSplitView {
            List(MainTab.allCases, selection: Binding(
                get: { MainTab(rawValue: appState.selectedMainTab) ?? .equalizer },
                set: { appState.selectedMainTab = $0.rawValue }
            )) { tab in
                HStack(spacing: 10) {
                    Image(systemName: tab.icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(tab.badgeColor.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    Text(tab.rawValue)
                        .font(.system(size: 13))
                }
                .padding(.vertical, 2)
                .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 195, ideal: 215, max: 240)
        } detail: {
            let currentTab = MainTab(rawValue: appState.selectedMainTab) ?? .equalizer
            VStack(spacing: 0) {
                if case .error = appState.engine.status {
                    HStack(spacing: 12) {
                        Image(systemName: "xmark.octagon.fill")
                            .font(.title3)
                            .foregroundStyle(.white)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("System Audio Recording Permission Not Granted")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                            Text("1. Open System Settings  →  2. Enable Equinox under Screen & System Audio Recording  →  3. Click Retry")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.95))
                        }
                        Spacer()
                        Button("Open System Settings") {
                            appState.openSystemAudioPermissionSettings()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white)
                        .foregroundStyle(Color.red)
                        .controlSize(.small)

                        Button("Retry") {
                            appState.engine.start()
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                        .foregroundStyle(.white)
                        .controlSize(.small)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color(red: 0.82, green: 0.10, blue: 0.14))
                }

                Group {
                    switch currentTab {
                    case .equalizer:
                        equalizerView
                    case .effects:
                        effectsView
                    case .spatial:
                        spatialView
                    case .presets:
                        presetsView
                    case .settings:
                        settingsView
                    case .about:
                        aboutView
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationTitle(currentTab.rawValue)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 740, minHeight: 540)
        .onAppear { appState.beginMetering() }
        .onDisappear { appState.endMetering() }
        .sheet(isPresented: $showingSaveSheet) {
            VStack(spacing: 14) {
                Text("Save Custom Preset")
                    .font(.headline)
                TextField("Preset Name", text: $newPresetName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 260)
                HStack {
                    Button("Cancel") { showingSaveSheet = false }
                    Spacer()
                    Button("Save") {
                        _ = appState.store.saveCurrentAsUserPreset(name: newPresetName)
                        newPresetName = ""
                        showingSaveSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newPresetName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(20)
        }
        .sheet(item: $renamingPreset) { preset in
            VStack(spacing: 14) {
                Text("Rename Preset")
                    .font(.headline)
                TextField("Preset Name", text: $renameText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 260)
                HStack {
                    Button("Cancel") { renamingPreset = nil }
                    Spacer()
                    Button("Rename") {
                        appState.store.renameUserPreset(preset.id, newName: renameText)
                        renamingPreset = nil
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(renameText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(20)
        }
        .sheet(isPresented: $showingSaveEnvSheet) {
            VStack(spacing: 14) {
                Text("Save Environmental Profile")
                    .font(.headline)
                TextField("Environment Name", text: $newEnvName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 260)
                HStack {
                    Button("Cancel") { showingSaveEnvSheet = false }
                    Spacer()
                    Button("Save") {
                        _ = appState.store.saveCurrentEnvironment(name: newEnvName)
                        newEnvName = ""
                        showingSaveEnvSheet = false
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newEnvName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(20)
        }
    }

    // MARK: - Equalizer Tab (System Settings Grouped Form)

    private var equalizerView: some View {
        Form {
            Section {
                Toggle(isOn: Binding(
                    get: { appState.store.activeParameters.isEnabled },
                    set: { appState.toggleMasterEQ($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("System-Wide Equalizer")
                        Text(appState.engine.status.descriptionText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Picker("Preset", selection: Binding(
                    get: { appState.store.selectedPresetID },
                    set: { id in
                        if let preset = appState.store.allPresets.first(where: { $0.id == id }) {
                            appState.store.selectPreset(preset)
                        }
                    }
                )) {
                    Section("Built-in") {
                        ForEach(appState.store.builtInPresets) { p in
                            Text(p.name).tag(p.id)
                        }
                    }
                    if !appState.store.userPresets.isEmpty {
                        Section("User Presets") {
                            ForEach(appState.store.userPresets) { p in
                                Text(p.name).tag(p.id)
                            }
                        }
                    }
                }

                HStack {
                    Spacer()
                    Button("Reset") {
                        appState.store.resetCurrentPreset()
                    }
                    Button("Save As Custom Preset...") {
                        newPresetName = ""
                        showingSaveSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            Section("Frequency Response") {
                EQCurveView(
                    parameters: appState.store.activeParameters,
                    spectrumBands: appState.spectrumBands,
                    compact: false,
                    onBandChange: { idx, gain in
                        appState.setBandGain(index: idx, value: gain)
                    }
                )
                .frame(height: 175)
                .padding(.vertical, 4)
            }

            Section("10-Band Graphic EQ & Preamp") {
                HStack(alignment: .bottom, spacing: 10) {
                    VStack(spacing: 6) {
                        Text(String(format: "%+.1f", appState.store.activeParameters.preampDB))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        VerticalGainSlider(
                            value: Binding(
                                get: { appState.store.activeParameters.preampDB },
                                set: { appState.setPreamp($0) }
                            ),
                            range: -12...12,
                            accent: .orange
                        )
                        .frame(width: 26, height: 136)
                        Text("Preamp")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                    .padding(.trailing, 4)

                    Divider().frame(height: 155)

                    ForEach(0..<EQConstants.bandCount, id: \.self) { index in
                        VStack(spacing: 6) {
                            Text(String(format: "%+.1f", appState.store.activeParameters.bandGainsDB[index]))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 34)
                            VerticalGainSlider(
                                value: Binding(
                                    get: { appState.store.activeParameters.bandGainsDB[index] },
                                    set: { appState.setBandGain(index: index, value: $0) }
                                ),
                                range: -12...12,
                                accent: .accentColor
                            )
                            .frame(width: 26, height: 136)
                            Text(EQConstants.bandLabels[index])
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Sound Effects Tab (System Settings Grouped Form)

    private var effectsView: some View {
        Form {
            Section("Tone & Presence") {
                effectRow(
                    title: "Bass Boost",
                    subtitle: "Enhances low-frequency punch with a warm 80 Hz low-shelf and subtle harmonic saturation.",
                    icon: "waveform.path.ecg",
                    color: .blue,
                    isOn: boolBinding(\.bassBoostEnabled)
                ) {
                    labeledSlider("Intensity", value: floatBinding(\.bassBoostAmount), range: 0...1, format: { "\(Int($0 * 100))%" })
                }

                effectRow(
                    title: "Loudness",
                    subtitle: "Applies a Fletcher-Munson contour to keep music full at low volumes.",
                    icon: "speaker.wave.3.fill",
                    color: .indigo,
                    isOn: boolBinding(\.loudnessEnabled)
                ) {
                    labeledSlider("Contour", value: floatBinding(\.loudnessAmount), range: 0...1, format: { "\(Int($0 * 100))%" })
                }

                effectRow(
                    title: "Clarity",
                    subtitle: "Boosts vocal presence (3.5 kHz) and high-frequency air (10 kHz).",
                    icon: "sparkles",
                    color: .cyan,
                    isOn: boolBinding(\.clarityEnabled)
                ) {
                    labeledSlider("Presence", value: floatBinding(\.clarityAmount), range: 0...1, format: { "\(Int($0 * 100))%" })
                }
            }

            Section("Spatial & Stereo") {
                effectRow(
                    title: "Virtual Surround",
                    subtitle: "Simulates a wider spatial soundstage using Haas delay and complementary all-pass filters.",
                    icon: "dot.radiowaves.left.and.right",
                    color: .purple,
                    isOn: boolBinding(\.virtualSurroundEnabled)
                ) {
                    labeledSlider("Depth", value: floatBinding(\.virtualSurroundAmount), range: 0...1, format: { "\(Int($0 * 100))%" })
                }

                effectRow(
                    title: "Stereo Width",
                    subtitle: "Adjusts stereo image width via Mid/Side processing (Mono to Extra Wide).",
                    icon: "arrow.left.and.right",
                    color: .teal,
                    isOn: boolBinding(\.stereoWidthEnabled)
                ) {
                    labeledSlider("Width", value: floatBinding(\.stereoWidth), range: 0...2, format: { "\(Int($0 * 100))%" })
                }

                effectRow(
                    title: "Crossfeed",
                    subtitle: "Blends low frequencies between channels for natural speaker-like headphone listening.",
                    icon: "headphones",
                    color: .mint,
                    isOn: boolBinding(\.crossfeedEnabled)
                ) {
                    labeledSlider("Feed", value: floatBinding(\.crossfeedAmount), range: 0...1, format: { "\(Int($0 * 100))%" })
                }
            }

            Section("Dynamics & Protection") {
                effectRow(
                    title: "Compressor",
                    subtitle: "Stereo-linked dynamic range control to tame loud peaks and lift quiet details.",
                    icon: "arrow.down.right.and.arrow.up.left",
                    color: .orange,
                    isOn: boolBinding(\.compressorEnabled)
                ) {
                    VStack(spacing: 6) {
                        labeledSlider("Threshold", value: floatBinding(\.compressorThresholdDB), range: -40...0, format: { String(format: "%.0f dB", $0) })
                        labeledSlider("Ratio", value: floatBinding(\.compressorRatio), range: 1...12, format: { String(format: "%.1f:1", $0) })
                        labeledSlider("Makeup", value: floatBinding(\.compressorMakeupDB), range: 0...12, format: { String(format: "+%.1f dB", $0) })
                    }
                }

                effectRow(
                    title: "Limiter",
                    subtitle: "Brickwall peak limiter that prevents digital clipping and distortion.",
                    icon: "shield.lefthalf.filled",
                    color: .green,
                    isOn: boolBinding(\.limiterEnabled)
                ) {
                    labeledSlider("Ceiling", value: floatBinding(\.limiterCeilingDB), range: -6...(-0.1), format: { String(format: "%.1f dB", $0) })
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - 3D Spatial Audio & Environmental Effects Tab

    private var spatialView: some View {
        Form {
            Section {
                Toggle(isOn: spatialBool(\.isEnabled)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Environmental Audio (Stereo Reverb)")
                        Text("Simulates physical acoustic spaces with early reflections, pre-delay, and late reverberation.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Picker("Reverb Engine", selection: Binding(
                    get: { appState.store.activeParameters.spatial.mode },
                    set: { appState.store.activeParameters.spatial.mode = $0; appState.store.save() }
                )) {
                    ForEach(SpatialEngineMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if appState.store.activeParameters.spatial.mode == .convolution {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Impulse Response (IR)")
                            Text(appState.store.activeParameters.spatial.irFilePath.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Built-in Synthetic Room IR")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Load WAV/AIFF IR...") { loadIRFileAction() }
                    }
                    if let err = irLoadError {
                        Text(err).font(.caption).foregroundStyle(.red)
                    }
                }
            }

            Section("Environment Presets (20 Spaces)") {
                Picker("Environment", selection: Binding(
                    get: { appState.store.selectedEnvironmentID ?? BuiltInEnvironments.all[0].id },
                    set: { id in
                        if let env = appState.store.allEnvironments.first(where: { $0.id == id }) {
                            if isPreviewingSpatial {
                                var next = env.parameters
                                next.binauralEnabled = appState.store.activeParameters.spatial.binauralEnabled
                                next.speakerSpreadDegrees = appState.store.activeParameters.spatial.speakerSpreadDegrees
                                appState.store.selectedEnvironmentID = env.id
                                appState.store.activeParameters.spatial = next
                            } else {
                                appState.store.selectEnvironment(env)
                            }
                        }
                    }
                )) {
                    Section("Built-in Environments") {
                        ForEach(appState.store.builtInEnvironments) { env in
                            Text("\(env.name) — \(env.category)").tag(env.id)
                        }
                    }
                    if !appState.store.userEnvironments.isEmpty {
                        Section("Custom Profiles") {
                            ForEach(appState.store.userEnvironments) { env in
                                Text(env.name).tag(env.id)
                            }
                        }
                    }
                }

                if let currentEnv = appState.store.allEnvironments.first(where: { $0.id == appState.store.selectedEnvironmentID }) {
                    Text(currentEnv.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    if isPreviewingSpatial {
                        Text("Preview Mode Active")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                        Spacer()
                        Button("Revert") {
                            if let saved = savedSpatialBeforePreview {
                                appState.store.activeParameters.spatial = saved
                            }
                            isPreviewingSpatial = false
                            savedSpatialBeforePreview = nil
                        }
                        Button("Apply") {
                            appState.store.save()
                            isPreviewingSpatial = false
                            savedSpatialBeforePreview = nil
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Button("Preview / Compare Mode") {
                            savedSpatialBeforePreview = appState.store.activeParameters.spatial
                            isPreviewingSpatial = true
                        }
                        Spacer()
                        Button("Save Custom Space...") {
                            newEnvName = ""
                            showingSaveEnvSheet = true
                        }
                    }
                }
            }

            Section("Acoustic Parameters") {
                labeledSlider("Room Size", value: spatialFloat(\.roomSize), range: 0...1, format: { "\(Int($0 * 100))%" })
                labeledSlider("Intensity", value: spatialFloat(\.reverbIntensity), range: 0...1, format: { "\(Int($0 * 100))%" })
                labeledSlider("Decay", value: spatialFloat(\.decayTimeSeconds), range: 0.15...12.0, format: { String(format: "%.2f s", $0) })
                labeledSlider("Wet / Dry", value: spatialFloat(\.wetDryMix), range: 0...1, format: { "\(Int($0 * 100))%" })
                labeledSlider("Width", value: spatialFloat(\.stereoWidth), range: 0...2, format: { "\(Int($0 * 100))%" })
                labeledSlider("Early Refl.", value: spatialFloat(\.earlyReflectionIntensity), range: 0...1, format: { "\(Int($0 * 100))%" })
                labeledSlider("Pre-Delay", value: spatialFloat(\.preDelayMs), range: 0...150, format: { String(format: "%.0f ms", $0) })
                labeledSlider("HF Damp", value: spatialFloat(\.highFrequencyDamping), range: 0...1, format: { "\(Int($0 * 100))%" })
                labeledSlider("Diffusion", value: spatialFloat(\.diffusion), range: 0...1, format: { "\(Int($0 * 100))%" })
            }
            .disabled(!appState.store.activeParameters.spatial.isEnabled)
            .opacity(appState.store.activeParameters.spatial.isEnabled ? 1.0 : 0.5)

            Section("Binaural 3D Spatialization (Headphones Only)") {
                Toggle(isOn: spatialBool(\.binauralEnabled)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("HRTF-Inspired Binaural Headphone Engine")
                        Text("Applies interaural time difference (ITD), head-shadow filtering, and distance air absorption for headphones.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if appState.store.activeParameters.spatial.binauralEnabled {
                    labeledSlider("Spread", value: spatialFloat(\.speakerSpreadDegrees), range: 15...90, format: { String(format: "%.0f°", $0) })
                    labeledSlider("Distance", value: spatialFloat(\.distanceMeters), range: 0.5...15.0, format: { String(format: "%.1f m", $0) })
                }
            }
        }
        .formStyle(.grouped)
    }

    private func spatialBool(_ kp: WritableKeyPath<SpatialParameters, Bool>) -> Binding<Bool> {
        Binding(
            get: { appState.store.activeParameters.spatial[keyPath: kp] },
            set: {
                appState.store.activeParameters.spatial[keyPath: kp] = $0
                if !isPreviewingSpatial { appState.store.save() }
            }
        )
    }

    private func spatialFloat(_ kp: WritableKeyPath<SpatialParameters, Float>) -> Binding<Float> {
        Binding(
            get: { appState.store.activeParameters.spatial[keyPath: kp] },
            set: {
                appState.store.activeParameters.spatial[keyPath: kp] = $0
                if !isPreviewingSpatial { appState.store.save() }
            }
        )
    }

    private func loadIRFileAction() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.wav, .aiff]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try appState.loadImpulseResponse(url: url)
                irLoadError = nil
            } catch {
                irLoadError = "Failed to load IR: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Presets Tab (System Settings Grouped Form)

    private var presetsView: some View {
        Form {
            Section {
                HStack {
                    Button("Import JSON...") { importPresetsAction() }
                    Button("Export User Presets...") { exportPresetsAction() }
                        .disabled(appState.store.userPresets.isEmpty)
                    Spacer()
                    Button("Save Current as Preset...") {
                        newPresetName = ""
                        showingSaveSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                if let err = importError {
                    Text(err).font(.caption).foregroundStyle(.red)
                }
            }

            Section("User Presets (\(appState.store.userPresets.count))") {
                if appState.store.userPresets.isEmpty {
                    Text("No custom presets yet. Adjust the Equalizer and click \"Save Current as Preset...\".")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(appState.store.userPresets) { preset in
                        presetRow(preset)
                    }
                }
            }

            Section("Built-in Presets (\(appState.store.builtInPresets.count))") {
                ForEach(appState.store.builtInPresets) { preset in
                    presetRow(preset)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func presetRow(_ preset: EQPreset) -> some View {
        HStack {
            Button {
                appState.store.selectPreset(preset)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: preset.id == appState.store.selectedPresetID ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(preset.id == appState.store.selectedPresetID ? Color.accentColor : Color.secondary)
                    Text(preset.name)
                        .fontWeight(preset.id == appState.store.selectedPresetID ? .semibold : .regular)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button("Duplicate") {
                _ = appState.store.duplicatePreset(preset)
            }
            .controlSize(.small)

            if !preset.isBuiltIn {
                Button("Rename") {
                    renameText = preset.name
                    renamingPreset = preset
                }
                .controlSize(.small)

                Button("Delete", role: .destructive) {
                    appState.store.deleteUserPreset(preset.id)
                }
                .controlSize(.small)
            }
        }
    }

    // MARK: - Settings Tab

    private var settingsView: some View {
        Form {
            Section("Audio Engine") {
                LabeledContent("Status") {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(appState.engine.status.isRunning ? Color.green : Color.secondary)
                            .frame(width: 8, height: 8)
                        Text(appState.engine.status.descriptionText)
                            .foregroundStyle(.secondary)
                    }
                }

                Picker("Output Device", selection: Binding(
                    get: { appState.store.selectedOutputDeviceUID ?? "" },
                    set: { appState.selectOutputDevice(uid: $0.isEmpty ? nil : $0) }
                )) {
                    Text("Follow System Default").tag("")
                    ForEach(appState.engine.outputDevices) { dev in
                        Text("\(dev.name) (\(Int(dev.sampleRate)) Hz)").tag(dev.uid)
                    }
                }

                HStack {
                    Button(appState.engine.status.isRunning ? "Restart Engine" : "Start Engine") {
                        appState.engine.start()
                    }
                    .buttonStyle(.borderedProminent)

                    if appState.engine.status.isRunning {
                        Button("Stop Engine") {
                            appState.engine.stop()
                        }
                    }

                    Button("Refresh Devices") {
                        appState.engine.refreshDevices()
                    }
                }
            }

            Section("General") {
                Toggle("Launch at Login", isOn: Binding(
                    get: { appState.launchAtLogin },
                    set: { appState.setLaunchAtLogin($0) }
                ))
                Toggle("Start Minimized to Menu Bar", isOn: Binding(
                    get: { appState.store.startMinimized },
                    set: { appState.store.startMinimized = $0; appState.store.save() }
                ))
            }

            Section("System Audio Integration") {
                Text("Equinox uses macOS Core Audio Process Taps (CATapMutedWhenTapped) for low-latency, driver-free system-wide audio processing. If Equinox quits or crashes, macOS automatically restores direct audio output.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("If you accidentally declined permission, enable Equinox under System Settings → Privacy & Security → Screen & System Audio Recording, then click Restart Engine.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    Button("Open Privacy & Security Settings") {
                        appState.openSystemAudioPermissionSettings()
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Retry Audio Engine") {
                        appState.engine.start()
                    }
                }
            }

            Section("Updates") {
                Toggle("Automatically Check for Updates", isOn: Binding(
                    get: { appState.updater.autoCheckEnabled },
                    set: { appState.updater.autoCheckEnabled = $0 }
                ))

                updateControlsRow
            }

            Section("Reset") {
                Button("Reset All Configuration & User Presets", role: .destructive) {
                    appState.store.resetAllConfiguration()
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - About Tab

    private var aboutView: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    if let icon = NSApp.applicationIconImage {
                        Image(nsImage: icon)
                            .resizable()
                            .frame(width: 64, height: 64)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Equinox")
                            .font(.title2.weight(.bold))
                        Text("Version \(appState.updater.currentVersion) (Build \(appState.updater.buildNumber))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Native macOS System-Wide Audio Equalizer & 3D Spatial DSP")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.vertical, 6)
            }

            Section("Software Updates") {
                Toggle("Automatically Check for Updates", isOn: Binding(
                    get: { appState.updater.autoCheckEnabled },
                    set: { appState.updater.autoCheckEnabled = $0 }
                ))
                updateControlsRow
            }

            Section("Details") {
                LabeledContent("Author", value: "tonywei92")
                LabeledContent("Audio Engine", value: "Core Audio Process Taps (Driver-Free)")
                LabeledContent("DSP Pipeline", value: "10-Band RBJ EQ, 8 Effects, 20-Space 3D Reverb")
                LabeledContent("License", value: "GNU GPL-3.0")
            }

            Section("Support") {
                Button {
                    appState.updater.openURL(URL(string: "https://ko-fi.com/tonysong")!)
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 1.0, green: 0.37, blue: 0.36), Color(red: 1.0, green: 0.62, blue: 0.24)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 40, height: 40)
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Enjoying Equinox? Support on Ko-fi")
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text("Fuel future macOS DSP features & updates · ko-fi.com/tonysong")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "arrow.up.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(10)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.37, blue: 0.36).opacity(0.12),
                                Color(red: 0.18, green: 0.83, blue: 0.75).opacity(0.08)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color(red: 1.0, green: 0.48, blue: 0.30).opacity(0.35), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            Section("Links") {
                HStack(spacing: 12) {
                    Button("GitHub Repository") {
                        appState.updater.openURL(appState.updater.repositoryURL)
                    }
                    Button("Latest Releases") {
                        appState.updater.openURL(appState.updater.releasesPageURL)
                    }
                    Button("Support on Ko-fi") {
                        appState.updater.openURL(URL(string: "https://ko-fi.com/tonysong")!)
                    }
                    Button("Report an Issue") {
                        appState.updater.openURL(URL(string: "https://github.com/tonywei92/equinox-dsp/issues")!)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private var updateControlsRow: some View {
        HStack {
            Button("Check for Updates") {
                appState.updater.checkForUpdates()
            }
            .disabled(appState.updater.status == .checking)

            Spacer()

            switch appState.updater.status {
            case .idle:
                Text("v\(appState.updater.currentVersion)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            case .checking:
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Checking...").font(.caption).foregroundStyle(.secondary)
                }
            case .upToDate:
                Text("You're up to date (v\(appState.updater.currentVersion))")
                    .font(.caption)
                    .foregroundStyle(.green)
            case .updateAvailable(let version, let pageURL, let zipURL):
                HStack(spacing: 8) {
                    Text("v\(version) available")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                    Button("Install & Relaunch") {
                        appState.updater.downloadAndInstallUpdate(version: version, zipURL: zipURL, fallbackPageURL: pageURL)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            case .downloading(let version):
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Downloading v\(version)...").font(.caption).foregroundStyle(.secondary)
                }
            case .installing(let version):
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Installing v\(version)...").font(.caption).foregroundStyle(.orange)
                }
            case .error(let msg):
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Helpers

    private func boolBinding(_ kp: WritableKeyPath<DSPParameters, Bool>) -> Binding<Bool> {
        Binding(
            get: { appState.store.activeParameters[keyPath: kp] },
            set: { appState.store.activeParameters[keyPath: kp] = $0; appState.store.save() }
        )
    }

    private func floatBinding(_ kp: WritableKeyPath<DSPParameters, Float>) -> Binding<Float> {
        Binding(
            get: { appState.store.activeParameters[keyPath: kp] },
            set: { appState.store.activeParameters[keyPath: kp] = $0; appState.store.save() }
        )
    }

    private func effectRow<Content: View>(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        isOn: Binding<Bool>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background((isOn.wrappedValue ? color : Color.secondary.opacity(0.4)).gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.body.weight(.medium))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: isOn)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            if isOn.wrappedValue {
                content()
                    .padding(.leading, 34)
                    .padding(.top, 2)
            }
        }
        .padding(.vertical, 2)
        .help(subtitle)
    }

    private func labeledSlider(
        _ title: String,
        value: Binding<Float>,
        range: ClosedRange<Float>,
        format: (Float) -> String
    ) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 68, alignment: .leading)
            Slider(
                value: Binding(
                    get: { Double(value.wrappedValue) },
                    set: { value.wrappedValue = Float($0) }
                ),
                in: Double(range.lowerBound)...Double(range.upperBound)
            )
            .controlSize(.small)
            Text(format(value.wrappedValue))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 54, alignment: .trailing)
        }
    }

    private func importPresetsAction() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                _ = try appState.store.importPresets(from: data)
                importError = nil
            } catch {
                importError = "Import failed: \(error.localizedDescription)"
            }
        }
    }

    private func exportPresetsAction() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Equinox-Presets.json"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try appState.store.exportPresets(appState.store.userPresets)
                try data.write(to: url)
                importError = nil
            } catch {
                importError = "Export failed: \(error.localizedDescription)"
            }
        }
    }
}

/// Native-feeling vertical gain slider for 10-band EQ & Preamp.
struct VerticalGainSlider: View {
    @Binding var value: Float
    let range: ClosedRange<Float>
    let accent: Color

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let w = geo.size.width
            let norm = CGFloat((value - range.lowerBound) / (range.upperBound - range.lowerBound))
            let thumbY = h - norm * h
            let zeroNorm = CGFloat((0 - range.lowerBound) / (range.upperBound - range.lowerBound))
            let zeroY = h - zeroNorm * h

            ZStack {
                Capsule()
                    .fill(Color.primary.opacity(0.12))
                    .frame(width: 4)

                Capsule()
                    .fill(accent.opacity(0.85))
                    .frame(width: 4, height: max(2, abs(zeroY - thumbY)))
                    .position(x: w / 2, y: (zeroY + thumbY) / 2)

                Circle()
                    .fill(Color(nsColor: .controlColor))
                    .overlay(Circle().stroke(accent, lineWidth: 2))
                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    .frame(width: 14, height: 14)
                    .position(x: w / 2, y: max(7, min(h - 7, thumbY)))
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let clampedY = max(0, min(h, gesture.location.y))
                        let t = 1.0 - Float(clampedY / h)
                        let raw = range.lowerBound + t * (range.upperBound - range.lowerBound)
                        value = abs(raw) < 0.25 ? 0.0 : (raw * 2).rounded() / 2
                    }
            )
            .onTapGesture(count: 2) {
                value = 0.0
            }
        }
    }
}
