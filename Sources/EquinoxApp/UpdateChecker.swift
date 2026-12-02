import Foundation
import AppKit

public enum UpdateStatus: Equatable, Sendable {
    case idle
    case checking
    case upToDate
    case updateAvailable(version: String, url: URL)
    case error(String)
}

@MainActor
public final class UpdateChecker: ObservableObject {
    @Published public private(set) var status: UpdateStatus = .idle

    public let currentVersion: String
    private let latestReleaseAPI = URL(string: "https://api.github.com/repos/tonywei92/equinox-dsp/releases/latest")!
    public let releasesPageURL = URL(string: "https://github.com/tonywei92/equinox-dsp/releases/latest")!

    public init() {
        self.currentVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
    }

    public func checkForUpdates() {
        status = .checking
        Task {
            do {
                var request = URLRequest(url: latestReleaseAPI)
                request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                request.setValue("Equinox/\(currentVersion)", forHTTPHeaderField: "User-Agent")
                request.timeoutInterval = 10

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                    status = .error("Could not reach GitHub Releases.")
                    return
                }

                struct ReleasePayload: Decodable {
                    let tag_name: String
                    let html_url: String
                }

                let payload = try JSONDecoder().decode(ReleasePayload.self, from: data)
                let latest = payload.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
                let url = URL(string: payload.html_url) ?? releasesPageURL

                if Self.isNewer(latest: latest, current: currentVersion) {
                    status = .updateAvailable(version: latest, url: url)
                } else {
                    status = .upToDate
                }
            } catch {
                status = .error("Update check failed.")
            }
        }
    }

    public func openDownloadPage(_ url: URL) {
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
