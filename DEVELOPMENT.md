# Equinox — Developer Guide & Technical Architecture

This document covers the internal DSP architecture, Core Audio system-wide routing, project structure, automated testing, and release packaging for **Equinox**.

## Project Structure

```text
Sources/
├── EquinoxDSP/      # Pure, UI-free, zero-allocation real-time stereo DSP engine
│   ├── BiquadFilter.swift         # Direct Form II Transposed RBJ biquads + analytical response
│   ├── DSPParameters.swift        # Serializable EQ & effect parameters
│   ├── SpatialParameters.swift    # 3D environmental reverb & binaural parameters
│   ├── EnvironmentalReverb.swift  # Algorithmic reverb, SIMD convolution IR & binaural ITD/ILD
│   ├── DSPChain.swift             # Lock-free parameter bridge + full stereo DSP graph
│   └── MeteringBuffer.swift       # Lock-free SPSC ring buffer + UI-thread vDSP FFT
├── EquinoxAudio/    # System-wide Core Audio routing & lifecycle
│   ├── CoreAudioHelpers.swift     # Device enumeration, PID->ProcessObject, virtual main volume
│   └── SystemAudioEngine.swift    # CATapDescription + private AggregateDevice + sleep/wake
├── EquinoxCore/     # Domain models & versioned JSON persistence
│   ├── Preset.swift               # 19 built-in EQ presets + EquinoxConfigFile schema
│   ├── EnvironmentPresets.swift   # 20 built-in 3D acoustic environments
│   └── PresetStore.swift          # CRUD, built-in immutability, JSON import/export
└── EquinoxApp/      # Native macOS SwiftUI + AppKit application
    ├── EquinoxApp.swift           # NSApplication + NSStatusItem + fade-in/out NSPopover
    ├── AppState.swift             # Engine/Store bridge, 30 Hz on-demand metering, IR loader
    ├── UpdateChecker.swift        # GitHub Releases API semantic version update checker
    ├── EQCurveView.swift          # Interactive frequency curve + live spectrum canvas
    ├── MenuBarPopoverView.swift   # Compact menu bar control panel
    └── MainWindowView.swift       # macOS System Settings-style 5-tab window
Tests/
├── EquinoxDSPTests/ # 12 automated DSP tests (EQ accuracy, limiter, effects, reverb, binaural)
└── EquinoxCoreTests/# 5 automated persistence, immutability, 19 presets & 20 environments tests
Scripts/
├── generate-icon.swift            # Generates 1024x1024 macOS squircle AppIcon
└── build-app.sh                   # Builds release .app bundle with Info.plist & ad-hoc signing
website/                           # React Three Fiber 3D landing page (GitHub Pages)
```

## System-Wide Audio Architecture

Equinox uses **Core Audio Process Taps** (`AudioHardwareCreateProcessTap`, macOS 14.2+) combined with a private `AudioAggregateDevice`:

1. **Feedback Prevention**: Translates Equinox's own PID to an `AudioObjectID` via `kAudioHardwarePropertyTranslatePIDToProcessObject` and excludes it from `CATapDescription(stereoGlobalTapButExcludeProcesses:)`.
2. **Automatic Crash Safety**: Uses `CATapMuteBehavior.mutedWhenTapped`. While Equinox's `IOProc` is reading the tap, macOS mutes direct hardware output from tapped apps. If Equinox quits or crashes, macOS immediately unmutes all apps and restores direct output.
3. **Real-Time Safety**: The Core Audio `IOProc` performs **zero heap allocations** and **zero blocking locks**. Parameter updates use `os_unfair_lock_trylock` on the audio thread and per-sample exponential smoothing (`~10–15 ms`) to eliminate zipper noise and clicks.
4. **Lifecycle Resilience**: Listens to `kAudioHardwarePropertyDefaultOutputDevice`, `kAudioHardwarePropertyDevices`, `kAudioHardwareServiceDeviceProperty_VirtualMainVolume`, and `NSWorkspace` sleep/wake notifications to rebuild cleanly across hardware changes.

## Build, Test & Package

```bash
# Run all 17 automated unit tests
swift test

# Build and ad-hoc sign build/Equinox.app
chmod +x Scripts/build-app.sh
./Scripts/build-app.sh

# Launch the built app
open build/Equinox.app
```

## 3D Landing Page (`website/`)

```bash
cd website
npm install
npm run dev     # Local dev server
npm run build   # Production build to website/dist
```

Pushes to `main` touching `website/` automatically deploy to GitHub Pages via `.github/workflows/pages.yml`.
