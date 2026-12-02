import Foundation
import Combine
import ServiceManagement
import AVFoundation
import SwiftUI
import EquinoxDSP
import EquinoxAudio
import EquinoxCore

/// Lock-free callback hub for 60fps GPU CALayer spectrum bars (zero SwiftUI @Published overhead).
@MainActor
public final class SpectrumModel {
    public var bands: [Float] = Array(repeating: 0, count: EQConstants.bandCount)
    private var listeners: [UUID: ([Float]) -> Void] = [:]

    public init() {}

    public func registerListener(id: UUID, handler: @escaping ([Float]) -> Void) {
        listeners[id] = handler
        handler(bands)
    }

    public func unregisterListener(id: UUID) {
        listeners.removeValue(forKey: id)
    }

    public func publish(_ next: [Float]) {
        bands = next
        for handler in listeners.values {
            handler(next)
        }
    }
}

@MainActor
public final class AppState: ObservableObject {
    public let engine: SystemAudioEngine
    public let store: PresetStore
    public let updater: UpdateChecker
    public let spectrum = SpectrumModel()

    @Published public var launchAtLogin: Bool = false
    @Published public var selectedMainTab: String = "Equalizer"

    private var lastPeakL: Float = 0
    private var lastPeakR: Float = 0

    private var cancellables = Set<AnyCancellable>()
    private var meterTimer: Timer?
    private var activeMeterSubscribers: Int = 0

    public init() {
        let dsp = DSPChain()
        self.engine = SystemAudioEngine(dspChain: dsp)
        self.store = PresetStore()
        self.updater = UpdateChecker()

        // Forward nested ObservableObject changes so SwiftUI views stay reactive
        engine.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        store.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        updater.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        // Sync active parameters -> DSP engine
        store.$activeParameters
            .sink { [weak self] params in
                self?.engine.updateParameters(params)
            }
            .store(in: &cancellables)

        // Restore saved output device preference
        engine.selectedOutputDeviceUID = store.selectedOutputDeviceUID
        engine.updateParameters(store.activeParameters)

        // Check Launch at Login status
        launchAtLogin = (SMAppService.mainApp.status == .enabled)

        // Start system-wide audio engine automatically
        engine.start()
    }

    public func setBandGain(index: Int, value: Float) {
        guard index >= 0 && index < EQConstants.bandCount else { return }
        let clamped = min(max(value, EQConstants.minGainDB), EQConstants.maxGainDB)
        store.activeParameters.bandGainsDB[index] = clamped
        store.save()
    }

    public func setPreamp(_ value: Float) {
        store.activeParameters.preampDB = min(max(value, -12.0), 12.0)
        store.save()
    }

    public func toggleMasterEQ(_ enabled: Bool) {
        store.activeParameters.isEnabled = enabled
        store.save()
    }

    public func selectOutputDevice(uid: String?) {
        store.selectedOutputDeviceUID = uid
        store.save()
        engine.selectOutputDevice(uid: uid)
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        } catch {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }

    public func openSystemAudioPermissionSettings() {
        // Deep-link directly to macOS System Settings -> Privacy & Security -> Screen & System Audio Recording
        let urls = [
            "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture",
            "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture",
            "x-apple.systempreferences:com.apple.preference.security"
        ]
        for raw in urls {
            if let url = URL(string: raw), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    public func loadImpulseResponse(url: URL) throws {
        let file = try AVAudioFile(forReading: url)
        let format = AVAudioFormat(standardFormatWithSampleRate: file.processingFormat.sampleRate, channels: 2)!
        let frameCount = AVAudioFrameCount(min(Int64(EnvironmentalReverb.maxIRLength), file.length))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        try file.read(into: buffer, frameCount: frameCount)
        let count = Int(buffer.frameLength)
        guard let ch0 = buffer.floatChannelData?[0] else { return }
        let ch1 = buffer.floatChannelData?[1] ?? ch0
        let left = Array(UnsafeBufferPointer(start: ch0, count: count))
        let right = Array(UnsafeBufferPointer(start: ch1, count: count))
        engine.dspChain.environmentalReverb.loadImpulseResponse(left: left, right: right)
        store.activeParameters.spatial.irFilePath = url.path
        store.activeParameters.spatial.mode = .convolution
        store.save()
    }

    // MARK: - On-Demand Metering (0% CPU when UI is closed)

    public func beginMetering() {
        activeMeterSubscribers += 1
        engine.isMeteringActive = true
        guard meterTimer == nil else { return }
        // 60 Hz buttery-smooth spectrum updates (isolated to SpectrumBarsLayer only)
        meterTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let (l, r) = self.engine.dspChain.metering.readPeaks()
                if l < 1e-5 && r < 1e-5 && self.lastPeakL < 1e-5 && self.lastPeakR < 1e-5 {
                    return
                }
                self.lastPeakL = l
                self.lastPeakR = r
                let raw = self.engine.dspChain.metering.computeSpectrumBands(sampleRate: self.engine.dspChain.sampleRate)
                var next = self.spectrum.bands
                for i in 0..<EQConstants.bandCount {
                    let target = raw[i]
                    // Fast attack, silky smooth 60fps decay
                    let coeff: Float = target > next[i] ? 0.45 : 0.16
                    next[i] = next[i] + (target - next[i]) * coeff
                }
                self.spectrum.publish(next)
            }
        }
    }

    public func endMetering() {
        activeMeterSubscribers = max(0, activeMeterSubscribers - 1)
        if activeMeterSubscribers == 0 {
            meterTimer?.invalidate()
            meterTimer = nil
            engine.isMeteringActive = false
        }
    }

    public func forceStopMetering() {
        activeMeterSubscribers = 0
        meterTimer?.invalidate()
        meterTimer = nil
        engine.isMeteringActive = false
    }
}
