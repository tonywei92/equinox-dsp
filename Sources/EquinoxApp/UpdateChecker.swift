import Foundation
import AppKit

public enum UpdateStatus: Equatable, Sendable {
    case idle
    case checking
    case upToDate
    case updateAvailable(version: String, pageURL: URL, zipURL: URL?)
    case downloading(version: String)
    case installing(version: String)
    case error(String)
}

@MainActor
public final class UpdateChecker: ObservableObject {
    @Published public private(set) var status: UpdateStatus = .idle
    @Published public var autoCheckEnabled: Bool {
        didSet {
            UserDefaults.standard.set(autoCheckEnabled, forKey: "equinox.autoCheckUpdates")
        }
    }

    public let currentVersion: String
    public let buildNumber: String
    private let latestReleaseAPI = URL(string: "https://api.github.com/repos/tonywei92/equinox-dsp/releases/latest")!
    public let releasesPageURL = URL(string: "https://github.com/tonywei92/equinox-dsp/releases/latest")!
    public let repositoryURL = URL(string: "https://github.com/tonywei92/equinox-dsp")!

    public init() {
        self.currentVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.1"
        self.buildNumber = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "2"
        if UserDefaults.standard.object(forKey: "equinox.autoCheckUpdates") == nil {
            self.autoCheckEnabled = true
        } else {
            self.autoCheckEnabled = UserDefaults.standard.bool(forKey: "equinox.autoCheckUpdates")
        }

        if autoCheckEnabled {
            // Check quietly in background shortly after launch
            Task {
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                checkForUpdates(silentIfUpToDate: true)
            }
        }
    }

    public func checkForUpdates(silentIfUpToDate: Bool = false) {
        if !silentIfUpToDate {
            status = .checking
        }
        Task {
            do {
                var request = URLRequest(url: latestReleaseAPI)
                request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                request.setValue("Equinox/\(currentVersion)", forHTTPHeaderField: "User-Agent")
                request.timeoutInterval = 10

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                    if !silentIfUpToDate { status = .error("Could not reach GitHub Releases.") }
                    return
                }

                struct ReleaseAsset: Decodable {
                    let name: String
                    let browser_download_url: String
                }
                struct ReleasePayload: Decodable {
                    let tag_name: String
                    let html_url: String
                    let assets: [ReleaseAsset]?
                }

                let payload = try JSONDecoder().decode(ReleasePayload.self, from: data)
                let latest = payload.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
                let pageURL = URL(string: payload.html_url) ?? releasesPageURL
                let zipAsset = payload.assets?.first(where: { $0.name.lowercased().hasSuffix(".zip") })
                let zipURL = zipAsset.flatMap { URL(string: $0.browser_download_url) }

                if Self.isNewer(latest: latest, current: currentVersion) {
                    status = .updateAvailable(version: latest, pageURL: pageURL, zipURL: zipURL)
                } else if !silentIfUpToDate {
                    status = .upToDate
                }
            } catch {
                if !silentIfUpToDate { status = .error("Update check failed.") }
            }
        }
    }

    /// Downloads the release .zip, extracts Equinox.app, replaces the current bundle, and relaunches.
    public func downloadAndInstallUpdate(version: String, zipURL: URL?, fallbackPageURL: URL) {
        guard let zipURL else {
            NSWorkspace.shared.open(fallbackPageURL)
            return
        }

        let currentAppPath = Bundle.main.bundlePath
        guard currentAppPath.hasSuffix(".app") else {
            NSWorkspace.shared.open(fallbackPageURL)
            return
        }

        status = .downloading(version: version)
        Task {
            do {
                let (tempZip, response) = try await URLSession.shared.download(from: zipURL)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                    status = .error("Download failed.")
                    return
                }

                status = .installing(version: version)
                let workDir = FileManager.default.temporaryDirectory
                    .appendingPathComponent("equinox-update-\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: workDir, withIntermediateDirectories: true)

                let zipDest = workDir.appendingPathComponent("Equinox.zip")
                try FileManager.default.moveItem(at: tempZip, to: zipDest)

                // Unzip via ditto
                let unzip = Process()
                unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
                unzip.arguments = ["-x", "-k", zipDest.path, workDir.path]
                try unzip.run()
                unzip.waitUntilExit()

                let extractedApp = workDir.appendingPathComponent("Equinox.app")
                guard FileManager.default.fileExists(atPath: extractedApp.path) else {
                    status = .error("Update archive did not contain Equinox.app.")
                    return
                }

                // Spawn detached shell script to swap the .app bundle after this process exits and relaunch
                let pid = ProcessInfo.processInfo.processIdentifier
                let script = """
                while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
                rm -rf "\(currentAppPath)"
                mv "\(extractedApp.path)" "\(currentAppPath)"
                open "\(currentAppPath)"
                rm -rf "\(workDir.path)"
                """
                let updater = Process()
                updater.executableURL = URL(fileURLWithPath: "/bin/sh")
                updater.arguments = ["-c", script]
                try updater.run()

                NSApp.terminate(nil)
            } catch {
                status = .error("Auto-update failed. Opening release page...")
                NSWorkspace.shared.open(fallbackPageURL)
            }
        }
    }

    public func openURL(_ url: URL) {
        NSWorkspace.shared.open(url)
    }

    public static func isNewer(latest: String, current: String) -> Bool {
        let l = latest.split(separator: ".").compactMap { Int($0) }
        let c = current.split(separator: ".").compactMap { Int($0) }
        let count = max(l.count, c.count)
        for i in 0..<count {
            let lv = i < l.count ? l[i] : 0
            let cv = i < c.count ? c[i] : 0
            if lv != cv { return lv > cv }
        }
        return false
    }
}
