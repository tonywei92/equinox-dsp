import Foundation
import CoreAudio
import AudioToolbox
import AppKit
import EquinoxDSP

public enum AudioEngineStatus: Equatable, Sendable {
    case stopped
    case running(deviceName: String, sampleRate: Double)
    case error(String)

    public var isRunning: Bool {
        if case .running = self { return true }
        return false
    }

    public var descriptionText: String {
        switch self {
        case .stopped:
            return "Stopped"
        case .running(let name, let rate):
            return "Active on \(name) (\(Int(rate)) Hz)"
        case .error(let msg):
            return "Error: \(msg)"
        }
    }
}

/// System-wide real-time audio engine using Core Audio Process Taps + Private Aggregate Device.
/// Uses CATapMutedWhenTapped so if Equinox crashes or quits, macOS immediately restores normal audio output.
@MainActor
public final class SystemAudioEngine: ObservableObject {
    public let dspChain: DSPChain
    public var isMeteringActive: Bool {
        get { dspChain.meteringEnabled }
        set { dspChain.meteringEnabled = newValue }
    }

    @Published public private(set) var status: AudioEngineStatus = .stopped
    @Published public private(set) var outputDevices: [AudioDeviceInfo] = []
    @Published public var selectedOutputDeviceUID: String? = nil // nil = Follow System Default
    @Published public private(set) var currentDeviceID: AudioObjectID? = nil
    @Published public var masterVolume: Float = 0.75
    @Published public private(set) var supportsMasterVolume: Bool = false

    private var tapID: AudioObjectID = kAudioObjectUnknown
    private var aggregateDeviceID: AudioObjectID = kAudioObjectUnknown
    private var ioProcID: AudioDeviceIOProcID?
    private var shouldBeRunning: Bool = false

    // Permission / silent-tap watchdog
    private final class TapSignalFlag: @unchecked Sendable {
        var sawNonZeroAudio: Bool = false
    }
    private let tapSignalFlag = TapSignalFlag()
    private var permissionWatchdogTask: Task<Void, Never>?

    private var defaultDeviceListenerBlock: AudioObjectPropertyListenerBlock?
    private var devicesListListenerBlock: AudioObjectPropertyListenerBlock?
    private var volumeListenerBlock: AudioObjectPropertyListenerBlock?
    private var volumeListenerDeviceID: AudioObjectID = kAudioObjectUnknown
    private var sleepObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?

    public init(dspChain: DSPChain = DSPChain()) {
        self.dspChain = dspChain
        refreshDevices()
        installSystemListeners()
    }

    deinit {
        if let obs = sleepObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
        }
        if let obs = wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
        }
    }

    public func refreshDevices() {
        outputDevices = CoreAudioSystem.allOutputDevices()
        if let activeID = resolveTargetOutputDeviceID() {
            currentDeviceID = activeID
            installVolumeListener(for: activeID)
            if let vol = CoreAudioSystem.masterVolume(for: activeID) {
                supportsMasterVolume = true
                masterVolume = vol
            } else {
                supportsMasterVolume = false
            }
        }
    }

    public func setSystemMasterVolume(_ value: Float) {
        masterVolume = max(0, min(1, value))
        if let devID = currentDeviceID {
            CoreAudioSystem.setMasterVolume(masterVolume, for: devID)
        }
    }

    public func updateParameters(_ params: DSPParameters) {
        dspChain.updateParameters(params)
    }

    public func start() {
        shouldBeRunning = true
        stopInternal(updateStatus: false)

        guard let targetDeviceID = resolveTargetOutputDeviceID(),
              let targetInfo = CoreAudioSystem.deviceInfo(for: targetDeviceID) else {
            status = .error("No audio output device available.")
            return
        }

        currentDeviceID = targetDeviceID
        installVolumeListener(for: targetDeviceID)
        if let vol = CoreAudioSystem.masterVolume(for: targetDeviceID) {
            supportsMasterVolume = true
            masterVolume = vol
        } else {
            supportsMasterVolume = false
        }

        do {
            tapSignalFlag.sawNonZeroAudio = false
            try startPipeline(outputDevice: targetInfo)
            status = .running(deviceName: targetInfo.name, sampleRate: targetInfo.sampleRate)
            startPermissionWatchdog()
        } catch {
            stopInternal(updateStatus: false)
            status = .error(error.localizedDescription)
        }
    }

    public func stop() {
        shouldBeRunning = false
        stopInternal(updateStatus: true)
    }

    public func selectOutputDevice(uid: String?) {
        selectedOutputDeviceUID = uid
        if shouldBeRunning {
            start()
        } else {
            refreshDevices()
        }
    }

    private func resolveTargetOutputDeviceID() -> AudioObjectID? {
        if let uid = selectedOutputDeviceUID,
           let match = outputDevices.first(where: { $0.uid == uid }) {
            return match.id
        }
        return CoreAudioSystem.defaultOutputDeviceID()
    }

    private func startPipeline(outputDevice: AudioDeviceInfo) throws {
        // 1. Exclude Equinox's own process from the global tap to prevent feedback loops.
        var excludedProcesses: [AudioObjectID] = []
        if let selfProcessID = CoreAudioSystem.currentProcessAudioObjectID() {
            excludedProcesses.append(selfProcessID)
        }

        let tapDescription = CATapDescription(stereoGlobalTapButExcludeProcesses: excludedProcesses)
        tapDescription.name = "Equinox System Tap"
        tapDescription.isPrivate = true
        tapDescription.muteBehavior = .mutedWhenTapped

        var newTapID = kAudioObjectUnknown
        let tapStatus = AudioHardwareCreateProcessTap(tapDescription, &newTapID)
        guard tapStatus == noErr, newTapID != kAudioObjectUnknown else {
            throw NSError(
                domain: "EquinoxAudio",
                code: Int(tapStatus),
                userInfo: [NSLocalizedDescriptionKey: "Failed to create system audio tap (OSStatus \(tapStatus)). Ensure System Audio Recording permission is granted in System Settings > Privacy & Security."]
            )
        }
        self.tapID = newTapID

        // 2. Create private aggregate device combining the tap (input) and target output device.
        let aggUID = "com.equinox.aggregate.\(UUID().uuidString)"
        let tapUIDString = tapDescription.uuid.uuidString
        let aggDescription: [String: Any] = [
            kAudioAggregateDeviceNameKey as String: "Equinox Engine",
            kAudioAggregateDeviceUIDKey as String: aggUID,
            kAudioAggregateDeviceIsPrivateKey as String: true,
            kAudioAggregateDeviceIsStackedKey as String: false,
            kAudioAggregateDeviceTapAutoStartKey as String: true,
            kAudioAggregateDeviceMasterSubDeviceKey as String: outputDevice.uid,
            kAudioAggregateDeviceSubDeviceListKey as String: [
                [kAudioSubDeviceUIDKey as String: outputDevice.uid]
            ],
            kAudioAggregateDeviceTapListKey as String: [
                [
                    kAudioSubTapUIDKey as String: tapUIDString,
                    kAudioSubTapDriftCompensationKey as String: true
                ]
            ]
        ]

        var newAggID = kAudioObjectUnknown
        let aggStatus = AudioHardwareCreateAggregateDevice(aggDescription as CFDictionary, &newAggID)
        guard aggStatus == noErr, newAggID != kAudioObjectUnknown else {
            throw NSError(
                domain: "EquinoxAudio",
                code: Int(aggStatus),
                userInfo: [NSLocalizedDescriptionKey: "Failed to create aggregate audio device (OSStatus \(aggStatus))."]
            )
        }
        self.aggregateDeviceID = newAggID

        // 3. Configure DSP sample rate & comfortable 512-frame buffer (~10.6ms) to minimize CPU wakeups.
        var bufferFrames: UInt32 = 512
        var bufAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyBufferFrameSize,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(newAggID, &bufAddr) {
            AudioObjectSetPropertyData(newAggID, &bufAddr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &bufferFrames)
        }

        let activeRate = CoreAudioSystem.nominalSampleRate(for: newAggID) ?? outputDevice.sampleRate
        dspChain.reconfigureForSampleRate(activeRate)

        // 4. Attach real-time IOProc (zero allocations, zero blocking locks).
        let dsp = self.dspChain
        let signalFlag = self.tapSignalFlag
        var newIOProcID: AudioDeviceIOProcID?
        let ioStatus = AudioDeviceCreateIOProcIDWithBlock(&newIOProcID, newAggID, nil) { _, inInputData, _, outOutputData, _ in
            let inList = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inInputData))
            let outList = UnsafeMutableAudioBufferListPointer(outOutputData)
            guard !inList.isEmpty, !outList.isEmpty else { return }

            let inBuf0 = inList[0]
            let outBuf0 = outList[0]
            guard let inData0 = inBuf0.mData, let outData0 = outBuf0.mData else { return }

            // Case A: Interleaved stereo Float32 (most common for stereo tap + output)
            if inBuf0.mNumberChannels >= 2 && outBuf0.mNumberChannels >= 2 {
                let bytesToCopy = min(Int(inBuf0.mDataByteSize), Int(outBuf0.mDataByteSize))
                memcpy(outData0, inData0, bytesToCopy)
                let frameCount = bytesToCopy / (MemoryLayout<Float>.size * Int(outBuf0.mNumberChannels))
                if outBuf0.mNumberChannels == 2 {
                    let floatPtr = outData0.assumingMemoryBound(to: Float.self)
                    if !signalFlag.sawNonZeroAudio {
                        let sampleCount = frameCount * 2
                        for i in stride(from: 0, to: sampleCount, by: 8) {
                            if abs(floatPtr[i]) > 1e-6 {
                                signalFlag.sawNonZeroAudio = true
                                break
                            }
                        }
                    }
                    dsp.processInterleavedStereo(buffer: floatPtr, frameCount: frameCount)
                }
                return
            }

            // Case B: Non-interleaved stereo Float32 (2 separate mono buffers)
            if inList.count >= 2, outList.count >= 2,
               let inData1 = inList[1].mData,
               let outData1 = outList[1].mData {
                let bytes0 = min(Int(inBuf0.mDataByteSize), Int(outBuf0.mDataByteSize))
                let bytes1 = min(Int(inList[1].mDataByteSize), Int(outList[1].mDataByteSize))
                memcpy(outData0, inData0, bytes0)
                memcpy(outData1, inData1, bytes1)
                let frameCount = min(bytes0, bytes1) / MemoryLayout<Float>.size
                let leftPtr = outData0.assumingMemoryBound(to: Float.self)
                let rightPtr = outData1.assumingMemoryBound(to: Float.self)
                if !signalFlag.sawNonZeroAudio {
                    for i in stride(from: 0, to: frameCount, by: 4) {
                        if abs(leftPtr[i]) > 1e-6 || abs(rightPtr[i]) > 1e-6 {
                            signalFlag.sawNonZeroAudio = true
                            break
                        }
                    }
                }
                dsp.processStereo(left: leftPtr, right: rightPtr, frameCount: frameCount)
            }
        }

        guard ioStatus == noErr, let procID = newIOProcID else {
            throw NSError(
                domain: "EquinoxAudio",
                code: Int(ioStatus),
                userInfo: [NSLocalizedDescriptionKey: "Failed to register audio IOProc (OSStatus \(ioStatus))."]
            )
        }
        self.ioProcID = procID

        let startStatus = AudioDeviceStart(newAggID, procID)
        guard startStatus == noErr else {
            throw NSError(
                domain: "EquinoxAudio",
                code: Int(startStatus),
                userInfo: [NSLocalizedDescriptionKey: "Failed to start audio device (OSStatus \(startStatus))."]
            )
        }
    }

    private func startPermissionWatchdog() {
        permissionWatchdogTask?.cancel()
        permissionWatchdogTask = Task { @MainActor [weak self] in
            var silentWhilePlayingTicks = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 750_000_000) // 0.75s
                guard let self, self.status.isRunning else { return }
                if self.tapSignalFlag.sawNonZeroAudio {
                    // Permission confirmed working! Stop watchdog.
                    return
                }
                if CoreAudioSystem.isAnyOtherProcessPlayingAudio() {
                    silentWhilePlayingTicks += 1
                    if silentWhilePlayingTicks >= 2 {
                        // Another app is outputting audio, yet our tap only received 0.0 silence -> permission denied.
                        // Immediately release the tap so macOS restores normal audio to the user's speakers/headphones!
                        self.shouldBeRunning = false
                        self.stopInternal(updateStatus: false)
                        self.status = .error("System Audio Recording permission was denied. Normal Mac audio has been restored.")
                        return
                    }
                } else {
                    silentWhilePlayingTicks = 0
                }
            }
        }
    }

    private func stopInternal(updateStatus: Bool) {
        permissionWatchdogTask?.cancel()
        permissionWatchdogTask = nil
        if aggregateDeviceID != kAudioObjectUnknown {
            if let procID = ioProcID {
                AudioDeviceStop(aggregateDeviceID, procID)
                AudioDeviceDestroyIOProcID(aggregateDeviceID, procID)
                ioProcID = nil
            }
            AudioHardwareDestroyAggregateDevice(aggregateDeviceID)
            aggregateDeviceID = kAudioObjectUnknown
        }
        if tapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = kAudioObjectUnknown
        }
        if updateStatus {
            status = .stopped
        }
    }

    private func installVolumeListener(for deviceID: AudioObjectID) {
        if volumeListenerDeviceID == deviceID, volumeListenerBlock != nil {
            return
        }
        if volumeListenerDeviceID != kAudioObjectUnknown, let oldBlock = volumeListenerBlock {
            var oldAddr = AudioObjectPropertyAddress(
                mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(volumeListenerDeviceID, &oldAddr, DispatchQueue.main, oldBlock)
            volumeListenerBlock = nil
            volumeListenerDeviceID = kAudioObjectUnknown
        }

        var volAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(deviceID, &volAddr) else { return }

        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self, let devID = self.currentDeviceID else { return }
                if let vol = CoreAudioSystem.masterVolume(for: devID) {
                    self.supportsMasterVolume = true
                    self.masterVolume = vol
                }
            }
        }
        volumeListenerBlock = block
        volumeListenerDeviceID = deviceID
        AudioObjectAddPropertyListenerBlock(deviceID, &volAddr, DispatchQueue.main, block)
    }

    private func installSystemListeners() {
        let systemObject = AudioObjectID(kAudioObjectSystemObject)

        // Default output device change listener
        var defaultDevAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let defaultBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.refreshDevices()
                if self.shouldBeRunning && self.selectedOutputDeviceUID == nil {
                    self.start()
                }
            }
        }
        defaultDeviceListenerBlock = defaultBlock
        AudioObjectAddPropertyListenerBlock(systemObject, &defaultDevAddr, DispatchQueue.main, defaultBlock)

        // Hardware device list change listener
        var devicesAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let devicesBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.refreshDevices()
            }
        }
        devicesListListenerBlock = devicesBlock
        AudioObjectAddPropertyListenerBlock(systemObject, &devicesAddr, DispatchQueue.main, devicesBlock)

        // Sleep / Wake recovery
        sleepObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stopInternal(updateStatus: true)
            }
        }

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                // Give Core Audio a moment to re-enumerate hardware after wake
                try? await Task.sleep(nanoseconds: 500_000_000)
                self.refreshDevices()
                if self.shouldBeRunning {
                    self.start()
                }
            }
        }
    }
}
