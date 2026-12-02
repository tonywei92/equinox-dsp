<p align="center">
  <img src="Resources/AppIcon.png" width="128" height="128" alt="Equinox App Icon" />
</p>

<h1 align="center">Equinox</h1>

<p align="center">
  <strong>System-Wide Audio Equalizer &amp; 3D Spatial Sound for macOS</strong>
</p>

<p align="center">
  <a href="https://github.com/tonywei92/equinox-dsp/releases/latest">
    <img src="https://img.shields.io/badge/Download-Latest%20Release-FF5A1F?style=for-the-badge&logo=apple&logoColor=white" alt="Download Latest Release" />
  </a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.2%2B-000000?logo=apple&logoColor=white" alt="macOS 14.2+" />
  <img src="https://img.shields.io/badge/No%20Virtual%20Drivers-Required-34C759" alt="Driver-Free" />
  <img src="https://img.shields.io/badge/License-GPL--3.0-blue.svg" alt="GPL-3.0 License" />
</p>

---

**Equinox** brings studio-grade equalization, audio enhancements, and 3D environmental acoustics to every app on your Mac—right from your menu bar. No virtual audio drivers, no admin passwords, and your Mac's volume keys keep working just like normal.

<p align="center">
  <img src="Resources/menu-preview.png" width="760" alt="Equinox macOS Menu Bar Equalizer" />
</p>

## Download & Install

1. Download **`Equinox-v1.0.0-macOS.zip`** from the **[Latest Release](https://github.com/tonywei92/equinox-dsp/releases/latest)**.
2. Unzip it and drag **Equinox.app** into your **Applications** folder.
3. Open **Equinox**. When macOS asks for **Screen & System Audio Recording** permission, click **Allow** (Equinox uses this solely to process system audio—it never records or transmits anything).
4. Click the equalizer icon in your **menu bar** to shape your sound.

> **Note:** Because Equinox is currently self-signed, if macOS shows an "unidentified developer" warning on first open, right-click **Equinox.app** → **Open** → **Open**.

## What You Get

- **Menu Bar Control Panel**: Instant fade-in/out popover with live spectrum visualization, master toggle, system volume slider, quick preset switching, sound effects, and 3D Spatial controls.
- **10-Band Graphic Equalizer**: Fine-tune `31 Hz` to `16 kHz` (`±12 dB`) with a smooth interactive curve, master preamp, and instant bypass.
- **19 Built-In Presets + Your Own**: Switch between Flat, Bass Boost, Deep Bass, Vocal, Podcast, Speech Clarity, Treble Boost, Classical, Jazz, Rock, Pop, Electronic, Hip-Hop, Acoustic, R&B, Gaming, Movie, Night Mode, and Headphone Optimization—or save, rename, import, and export your own custom presets.
- **8 Sound Effects**: Bass Boost, Virtual Surround, Stereo Width, Loudness, Clarity, Compressor, Limiter (prevents clipping/distortion), and Crossfeed (natural speaker-like listening on headphones).
- **3D Spatial Audio (20 Environments)**: Experience your music inside a Cathedral, Concert Hall, Studio, Living Room, Stadium, Cave, Underwater, Space, and 12 more acoustic environments—plus custom Impulse Response (`.wav`/`.aif`) support and Binaural 3D headphone spatialization.
- **Built-In Update Checker**: Check for new releases directly in **Settings → Updates**.

## Requirements

- **macOS 14.2 (Sonoma)** or newer (Apple Silicon & Intel).
- Some DRM-protected video streams may opt out of system audio processing by macOS design.

## Uninstall

1. Quit Equinox from the menu bar.
2. Delete **Equinox.app** from your Applications folder.
3. *(Optional)* Delete `~/Library/Application Support/Equinox` to remove saved presets.

## For Developers

Looking to build from source, explore the real-time DSP architecture, or contribute? See **[DEVELOPMENT.md](DEVELOPMENT.md)**.

## Support Equinox

<p align="center">
  <a href="https://ko-fi.com/tonysong" target="_blank">
    <img src="Resources/kofi-banner.svg?v=2" alt="Support Equinox on Ko-fi" width="620" />
  </a>
</p>

## License

Equinox is open source under the **GNU General Public License v3.0 (GPL-3.0)**—see [LICENSE](LICENSE).
