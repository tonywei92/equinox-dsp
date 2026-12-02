import SwiftUI
import EquinoxDSP
import EquinoxCore

/// Compact, menu bar-first floating control panel.
struct MenuBarPopoverView: View {
    @ObservedObject var appState: AppState
    let onOpenMainWindow: (String) -> Void
    let onQuit: () -> Void

    @State private var showingQuickSave = false
    @State private var quickPresetName = ""

    var body: some View {
        VStack(spacing: 12) {
            // Header: Title, status dot, Master EQ toggle
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 8, height: 8)
                    Text("Equinox")
                        .font(.system(size: 14, weight: .semibold))
                    Text("v\(appState.updater.currentVersion)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                }

                Spacer()

                if case .updateAvailable(let ver, let pageURL, let zipURL) = appState.updater.status {
                    Button("Update v\(ver)") {
                        appState.updater.downloadAndInstallUpdate(version: ver, zipURL: zipURL, fallbackPageURL: pageURL)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .controlSize(.mini)
                    .help("Download & install Equinox v\(ver)")
                }

                Toggle("", isOn: Binding(
                    get: { appState.store.activeParameters.isEnabled },
                    set: { appState.toggleMasterEQ($0) }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
                .help("Toggle Master Equalizer")
            }

            // High-contrast red permission notice when audio tap fails / permission denied
            if case .error = appState.engine.status {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "xmark.octagon.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                        Text("System Audio Permission Required")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("1. Click Open System Settings below")
                        Text("2. Turn ON Equinox in Screen & System Audio Recording")
                        Text("3. Return here and click Retry")
                    }
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.95))

                    HStack(spacing: 8) {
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
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.85, green: 0.12, blue: 0.16), Color(red: 0.68, green: 0.08, blue: 0.12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.red.opacity(0.9), lineWidth: 1.5)
                )
            } else {
                HStack {
                    Text(appState.engine.status.descriptionText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer()
                    if !appState.engine.status.isRunning {
                        Button("Start") {
                            appState.engine.start()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.mini)
                    }
                }
            }

            // Master volume (only shown when active output device supports it)
            if appState.engine.supportsMasterVolume {
                HStack(spacing: 8) {
                    Image(systemName: appState.engine.masterVolume < 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 16)
                    Slider(
                        value: Binding(
                            get: { Double(appState.engine.masterVolume) },
                            set: { appState.engine.setSystemMasterVolume(Float($0)) }
                        ),
                        in: 0...1
                    )
                    .controlSize(.small)
                    Text("\(Int(appState.engine.masterVolume * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 34, alignment: .trailing)
                }
            }

            // Preset selector
            HStack(spacing: 8) {
                Menu {
                    Section("Built-in Presets") {
                        ForEach(appState.store.builtInPresets) { preset in
                            Button {
                                appState.store.selectPreset(preset)
                            } label: {
                                if preset.id == appState.store.selectedPresetID {
                                    Label(preset.name, systemImage: "checkmark")
                                } else {
                                    Text(preset.name)
                                }
                            }
                        }
                    }
                    if !appState.store.userPresets.isEmpty {
                        Section("User Presets") {
                            ForEach(appState.store.userPresets) { preset in
                                Button {
                                    appState.store.selectPreset(preset)
                                } label: {
                                    if preset.id == appState.store.selectedPresetID {
                                        Label(preset.name, systemImage: "checkmark")
                                    } else {
                                        Text(preset.name)
                                    }
                                }
                            }
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(.secondary)
                        Text(appState.store.selectedPreset?.name ?? "Custom")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .menuStyle(.borderlessButton)

                Button {
                    quickPresetName = ""
                    showingQuickSave.toggle()
                } label: {
                    Image(systemName: "plus")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Save current EQ as a custom preset")

                Button {
                    appState.store.resetCurrentPreset()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Reset to preset defaults")
            }

            if showingQuickSave {
                HStack(spacing: 6) {
                    TextField("New preset name...", text: $quickPresetName)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .onSubmit { saveQuickPreset() }
                    Button("Save") { saveQuickPreset() }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(quickPresetName.trimmingCharacters(in: .whitespaces).isEmpty)
                    Button {
                        showingQuickSave = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Compact interactive EQ Curve + Live Spectrum
            EQCurveView(
                parameters: appState.store.activeParameters,
                spectrumBands: appState.spectrumBands,
                compact: true,
                onBandChange: { index, gain in
                    appState.setBandGain(index: index, value: gain)
                }
            )
            .frame(height: 112)

            // Quick Sound Effects toggles
            VStack(alignment: .leading, spacing: 6) {
                Text("Sound Effects")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    effectPill("Bass Boost", icon: "waveform.path.ecg", hint: "Enhances low-frequency punch with a warm 80 Hz low-shelf and subtle harmonic saturation.", isOn: binding(\.bassBoostEnabled))
                    effectPill("Surround", icon: "dot.radiowaves.left.and.right", hint: "Simulates a wider spatial soundstage using Haas delay and complementary all-pass filters.", isOn: binding(\.virtualSurroundEnabled))
                    effectPill("Stereo Width", icon: "arrow.left.and.right", hint: "Adjusts stereo image width via Mid/Side processing, from mono to extra wide.", isOn: binding(\.stereoWidthEnabled))
                    effectPill("Loudness", icon: "speaker.wave.3", hint: "Applies a Fletcher-Munson low and high contour to keep music full at low volumes.", isOn: binding(\.loudnessEnabled))
                    effectPill("Clarity", icon: "sparkles", hint: "Boosts vocal presence (~3.5 kHz) and high-frequency air (~10 kHz) for crisp detail.", isOn: binding(\.clarityEnabled))
                    effectPill("Compressor", icon: "arrow.down.right.and.arrow.up.left", hint: "Smooths dynamic range by taming loud peaks and bringing up quieter details.", isOn: binding(\.compressorEnabled))
                    effectPill("Limiter", icon: "shield.lefthalf.filled", hint: "Brickwall peak limiter that prevents digital clipping and distortion.", isOn: binding(\.limiterEnabled))
                    effectPill("Crossfeed", icon: "headphones", hint: "Blends low frequencies between left and right channels for natural speaker-like headphone listening.", isOn: binding(\.crossfeedEnabled))
                }
            }

            // Quick 3D Spatial Audio controls
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("3D Spatial Audio")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { appState.store.activeParameters.spatial.isEnabled },
                        set: {
                            appState.store.activeParameters.spatial.isEnabled = $0
                            appState.store.save()
                        }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
                    .help("Enable or disable 3D environmental reverb")
                }

                HStack(spacing: 6) {
                    Menu {
                        Section("Environments (20)") {
                            ForEach(appState.store.builtInEnvironments) { env in
                                Button {
                                    appState.store.selectEnvironment(env)
                                } label: {
                                    if env.id == appState.store.selectedEnvironmentID {
                                        Label(env.name, systemImage: "checkmark")
                                    } else {
                                        Text(env.name)
                                    }
                                }
                            }
                        }
                        if !appState.store.userEnvironments.isEmpty {
                            Section("Custom Spaces") {
                                ForEach(appState.store.userEnvironments) { env in
                                    Button {
                                        appState.store.selectEnvironment(env)
                                    } label: {
                                        if env.id == appState.store.selectedEnvironmentID {
                                            Label(env.name, systemImage: "checkmark")
                                        } else {
                                            Text(env.name)
                                        }
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "cube.transparent.fill")
                                .font(.caption)
                                .foregroundStyle(.cyan)
                            Text(appState.store.allEnvironments.first(where: { $0.id == appState.store.selectedEnvironmentID })?.name ?? "Select Environment")
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .menuStyle(.borderlessButton)

                    Button {
                        appState.store.activeParameters.spatial.binauralEnabled.toggle()
                        appState.store.save()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "headphones")
                                .font(.caption)
                            Text("3D")
                                .font(.caption.weight(.medium))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            appState.store.activeParameters.spatial.binauralEnabled ? Color.cyan.opacity(0.22) : Color.primary.opacity(0.05),
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(appState.store.activeParameters.spatial.binauralEnabled ? Color.cyan.opacity(0.6) : Color.clear, lineWidth: 1)
                        )
                        .foregroundStyle(appState.store.activeParameters.spatial.binauralEnabled ? Color.cyan : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .help("Binaural 3D Headphone Spatialization (ITD, head-shadow & distance — Headphones Only)")
                }

                if appState.store.activeParameters.spatial.isEnabled {
                    HStack(spacing: 8) {
                        Text("Mix")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(width: 24, alignment: .leading)
                        Slider(
                            value: Binding(
                                get: { Double(appState.store.activeParameters.spatial.wetDryMix) },
                                set: {
                                    appState.store.activeParameters.spatial.wetDryMix = Float($0)
                                    appState.store.save()
                                }
                            ),
                            in: 0...1
                        )
                        .controlSize(.mini)
                        Text("\(Int(appState.store.activeParameters.spatial.wetDryMix * 100))%")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 30, alignment: .trailing)
                    }
                }
            }

            Divider()

            // Footer actions
            HStack {
                Button {
                    onOpenMainWindow("Equalizer")
                } label: {
                    Label("Open Full Window", systemImage: "macwindow")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)

                Spacer()

                Button {
                    appState.updater.openURL(URL(string: "https://ko-fi.com/tonysong")!)
                } label: {
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.caption)
                        .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.36).opacity(0.85))
                }
                .buttonStyle(.plain)
                .help("Support tonywei92 on Ko-fi")
                .padding(.trailing, 6)

                Button("About") {
                    onOpenMainWindow("About")
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.trailing, 8)

                Button("Quit", role: .destructive) {
                    onQuit()
                }
                .buttonStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(width: 340)
        .onAppear { appState.beginMetering() }
        .onDisappear { appState.endMetering() }
    }

    private func saveQuickPreset() {
        let trimmed = quickPresetName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        _ = appState.store.saveCurrentAsUserPreset(name: trimmed)
        quickPresetName = ""
        showingQuickSave = false
    }

    private var statusColor: Color {
        switch appState.engine.status {
        case .running: return appState.store.activeParameters.isEnabled ? .green : .orange
        case .stopped: return .secondary
        case .error: return .red
        }
    }

    private func binding(_ keyPath: WritableKeyPath<DSPParameters, Bool>) -> Binding<Bool> {
        Binding(
            get: { appState.store.activeParameters[keyPath: keyPath] },
            set: { newValue in
                appState.store.activeParameters[keyPath: keyPath] = newValue
                appState.store.save()
            }
        )
    }

    private func effectPill(_ title: String, icon: String, hint: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                isOn.wrappedValue ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.05),
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(isOn.wrappedValue ? Color.accentColor.opacity(0.5) : Color.clear, lineWidth: 1)
            )
            .foregroundStyle(isOn.wrappedValue ? Color.accentColor : Color.primary)
        }
        .buttonStyle(.plain)
        .help(hint)
    }
}
