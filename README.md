<p align="center">
  <img src="Resources/AppIcon.png" width="128" height="128" alt="Equinox App Icon" />
</p>

<h1 align="center">Equinox</h1>

<p align="center">
  <strong>Native macOS System-Wide Audio Equalizer &amp; Real-Time DSP Engine</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.2%2B-000000?logo=apple&logoColor=white" alt="macOS 14.2+" />
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6" />
  <img src="https://img.shields.io/badge/License-GPL--3.0-blue.svg" alt="GPL-3.0 License" />
  <img src="https://img.shields.io/badge/Driver--Free-Core%20Audio%20Process%20Taps-34C759" alt="Driver-Free" />
</p>

---

**Equinox** is a lightweight, menu bar-first macOS audio equalizer that processes system-wide audio in real time with minimal latency—**without installing any virtual audio drivers or kernel extensions**.

Built natively with **Swift**, **SwiftUI**, **Core Audio Process Taps**, and **Accelerate (`vDSP`)**.

## Features

- **Driver-Free System-Wide Audio**: Uses macOS Core Audio Process Taps (`CATapMutedWhenTapped`) + a private `AudioAggregateDevice`. Hardware volume keys keep working, and if Equinox quits or crashes, macOS immediately restores normal audio output.
- **10-Band Graphic Equalizer**: Precision RBJ Direct Form II Transposed biquad filters at `31, 62, 125, 250, 500, 1k, 2k, 4k, 8k, 16k Hz` (`-12 dB` to `+12 dB`), master preamp, click-free bypass crossfade, and per-sample parameter smoothing.
- **8 Real DSP Sound Effects**:
  - **Bass Boost**: 80 Hz low-shelf + gentle harmonic saturation.
  - **Virtual Surround**: Haas delay + complementary stereo all-pass spatializer.
  - **Stereo Width**: Mid/Side stereo image control (`0%` mono to `200%` wide).
  - **Loudness**: Fletcher-Munson contour for low-volume listening.
  - **Clarity**: Vocal presence (`3.5 kHz`) and high-frequency air (`10 kHz`).
  - **Compressor**: Stereo-linked feed-forward dynamic range compressor.
  - **Limiter**: Brickwall peak limiter (`-0.3 dBFS` ceiling) to prevent digital clipping.
  - **Crossfeed**: BS2B-inspired low-passed contralateral feed for natural headphone imaging.
- **19 Built-In Presets + Custom User Presets**: Includes Flat, Bass Boost, Deep Bass, Vocal, Podcast, Speech Clarity, Treble Boost, Classical, Jazz, Rock, Pop, Electronic, Hip-Hop, Acoustic, R&B, Gaming, Movie, Night Mode, and Headphone Optimization. Create, rename, duplicate, delete, import, and export custom presets as JSON.
- **Menu Bar-First & System Settings UI**: Instant fade-in/out menu bar popover with live `vDSP` FFT spectrum visualization, plus a native macOS System Settings-style full window.
- **Resilient Lifecycle**: Automatically adapts to output device switching (speakers, AirPods, DACs), sample rate changes, and macOS sleep/wake cycles.

## Architecture

```text
Sources/
├── EquinoxDSP/      # Pure, UI-free, zero-allocation real-time stereo DSP engine
├── EquinoxAudio/    # Core Audio Process Tap, private Aggregate Device & lifecycle monitor
├── EquinoxCore/     # 19 built-in presets, user preset CRUD, versioned JSON persistence
└── EquinoxApp/      # Native macOS menu bar popover + System Settings-style window
Tests/
├── EquinoxDSPTests/ # Automated frequency response, gain, limiter & effect unit tests
└── EquinoxCoreTests/# Preset immutability, CRUD, persistence & import/export tests
website/             # Interactive 3D React Three Fiber landing page (GitHub Pages)
```

## Requirements & Permissions

- **macOS 14.2 (Sonoma)** or newer (Apple Silicon & Intel).
- **System Audio Recording Permission**: On first launch, grant **Screen & System Audio Recording** permission when prompted (`System Settings → Privacy & Security → Screen & System Audio Recording`).
- **Known Limitations**: DRM-protected media streams (such as certain FairPlay video players) may opt out of Core Audio Process Taps by macOS design.

## Build, Test & Run

```bash
# Run automated DSP and Preset unit tests
swift test

# Build the signed macOS .app bundle with custom AppIcon.icns
chmod +x Scripts/build-app.sh
./Scripts/build-app.sh

# Launch Equinox
open build/Equinox.app
```

## Uninstallation

Equinox installs zero kernel extensions or HAL drivers:
1. Quit Equinox from the menu bar.
2. Delete `Equinox.app`.
3. Optionally remove `~/Library/Application Support/Equinox`.

## License

Equinox is licensed under the **GNU General Public License v3.0 (GPL-3.0)**—see [LICENSE](LICENSE) for details. Derivative works and modifications must also be shared under GPL-3.0.
