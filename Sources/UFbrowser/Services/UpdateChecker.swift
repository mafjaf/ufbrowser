import Foundation
import AppKit

struct UpdateRelease: Identifiable, Equatable {
    let version: String
    let name: String
    let notes: String
    let pageURL: URL?
    let assetURL: URL?
    let assetName: String?

    var id: String { version + "-" + (assetName ?? "release") }
}

enum UpdateError: LocalizedError {
    case invalidRepository
    case network
    case releaseNotFound
    case downloadFailed
    case appNotFound
    case invalidBundle
    case notWritable
    case processFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidRepository: return L10n.tr("Enter a GitHub repository as owner/repo.")
        case .network: return L10n.tr("The update server could not be reached.")
        case .releaseNotFound: return L10n.tr("No GitHub release was found.")
        case .downloadFailed: return L10n.tr("The update could not be downloaded.")
        case .appNotFound: return L10n.tr("The downloaded archive did not contain an app.")
        case .invalidBundle: return L10n.tr("The downloaded app failed validation.")
        case .notWritable: return L10n.tr("The app folder is not writable. Move UFbrowser to Applications and try again.")
        case .processFailed(let message): return message.isEmpty ? L10n.tr("The update process failed.") : message
        }
    }
}

@MainActor
final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()

    @Published var isChecking = false
    @Published var isInstalling = false
    @Published var availableRelease: UpdateRelease? {
        didSet { isBannerVisible = availableRelease != nil }
    }
    @Published private(set) var isBannerVisible = false
    @Published var status: String?
    @Published var errorMessage: String?

    private let session = URLSession.shared
    private let lastCheckKey = "UFbrowser.lastUpdateCheck"
    private let checkInterval: TimeInterval = 60 * 60 * 24

    private init() {}

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    func autoCheckIfNeeded(repository: String, enabled: Bool) {
        guard enabled, !normalize(repository).isEmpty else { return }
        let last = UserDefaults.standard.double(forKey: lastCheckKey)
        guard last == 0 || Date().timeIntervalSince1970 - last > checkInterval else { return }
        check(repository: repository)
    }

    func check(repository: String) {
        let repo = normalize(repository)
        guard !repo.isEmpty else {
            errorMessage = UpdateError.invalidRepository.localizedDescription
            return
        }
        guard !isChecking else { return }
        isChecking = true
        errorMessage = nil
        status = nil

        Task {
            defer { isChecking = false }
            do {
                let release = try await fetchLatest(repository: repo)
                UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastCheckKey)
                if isNewer(release.version, than: currentVersion) {
                    availableRelease = release
                    status = L10n.format("Version %@ is available.", release.version)
                } else {
                    availableRelease = nil
                    status = L10n.format("You are up to date (%@).", currentVersion)
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func hideBanner() {
        isBannerVisible = false
    }

    func dismissUpdate() {
        availableRelease = nil
    }

    func install(_ release: UpdateRelease) {
        guard !isInstalling else { return }
        guard let assetURL = release.assetURL, let assetName = release.assetName else {
            errorMessage = L10n.tr("No downloadable release asset was found.")
            return
        }

        let lowercasedName = assetName.lowercased()
        if lowercasedName.hasSuffix(".dmg") || lowercasedName.hasSuffix(".pkg") {
            NSWorkspace.shared.open(assetURL)
            status = L10n.tr("The installer download was opened in your browser.")
            return
        }
        guard lowercasedName.hasSuffix(".zip") else {
            errorMessage = L10n.tr("This release asset cannot be installed automatically.")
            return
        }

        isInstalling = true
        errorMessage = nil
        status = L10n.tr("Downloading update…")

        Task {
            do {
                let tempRoot = FileManager.default.temporaryDirectory
                    .appendingPathComponent("UFbrowser-update-\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
                let archive = tempRoot.appendingPathComponent(assetName)

                let (downloadURL, response) = try await session.download(from: assetURL)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    throw UpdateError.downloadFailed
                }
                try FileManager.default.moveItem(at: downloadURL, to: archive)

                status = L10n.tr("Extracting update…")
                let extracted = tempRoot.appendingPathComponent("extracted", isDirectory: true)
                try FileManager.default.createDirectory(at: extracted, withIntermediateDirectories: true)
                try runProcess("/usr/bin/ditto", ["-x", "-k", archive.path, extracted.path])
                guard let appURL = try findApp(in: extracted) else {
                    throw UpdateError.appNotFound
                }
                try validate(appURL)
                try scheduleInstall(from: appURL, tempRoot: tempRoot)

                status = L10n.tr("The app will restart to finish the update.")
                try await Task.sleep(nanoseconds: 800_000_000)
                NSApplication.shared.terminate(nil)
            } catch {
                isInstalling = false
                errorMessage = error.localizedDescription
            }
        }
    }

    private func fetchLatest(repository: String) async throws -> UpdateRelease {
        guard let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest") else {
            throw UpdateError.invalidRepository
        }
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("UFbrowser", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw UpdateError.network }
        if http.statusCode == 404 { throw UpdateError.releaseNotFound }
        guard (200..<300).contains(http.statusCode) else { throw UpdateError.network }

        let payload = try JSONDecoder().decode(GitHubRelease.self, from: data)
        let version = payload.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
        let assets = payload.assets ?? []
        let preferred = assets.first(where: { $0.name.lowercased().hasSuffix(".zip") })
            ?? assets.first(where: { $0.name.lowercased().hasSuffix(".dmg") })
            ?? assets.first(where: { $0.name.lowercased().hasSuffix(".pkg") })

        return UpdateRelease(
            version: version,
            name: payload.name ?? payload.tagName,
            notes: payload.body ?? "",
            pageURL: URL(string: payload.htmlURL),
            assetURL: preferred.flatMap { URL(string: $0.browserDownloadURL) },
            assetName: preferred?.name
        )
    }

    private func normalize(_ repository: String) -> String {
        var value = repository.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("https://github.com/") {
            value = String(value.dropFirst("https://github.com/".count))
        } else if value.hasPrefix("http://github.com/") {
            value = String(value.dropFirst("http://github.com/".count))
        }
        if value.hasSuffix(".git") {
            value = String(value.dropLast(4))
        }
        let parts = value.split(separator: "/")
        guard parts.count >= 2 else { return "" }
        return "\(parts[0])/\(parts[1])"
    }

    private func isNewer(_ candidate: String, than current: String) -> Bool {
        let left = versionParts(candidate)
        let right = versionParts(current)
        for index in 0..<max(left.count, right.count) {
            let a = index < left.count ? left[index] : 0
            let b = index < right.count ? right[index] : 0
            if a != b { return a > b }
        }
        return false
    }

    private func versionParts(_ value: String) -> [Int] {
        value.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
    }

    private func findApp(in directory: URL) throws -> URL? {
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }
        for case let url as URL in enumerator where url.pathExtension.lowercased() == "app" {
            return url
        }
        return nil
    }

    private func validate(_ appURL: URL) throws {
        guard let bundle = Bundle(url: appURL),
              bundle.bundleIdentifier == Bundle.main.bundleIdentifier,
              let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              !version.isEmpty else {
            throw UpdateError.invalidBundle
        }
        try runProcess("/usr/bin/codesign", ["--verify", "--deep", "--strict", appURL.path])
    }

    private func scheduleInstall(from newApp: URL, tempRoot: URL) throws {
        let destination = Bundle.main.bundleURL
        let parent = destination.deletingLastPathComponent()
        guard FileManager.default.isWritableFile(atPath: parent.path) else {
            throw UpdateError.notWritable
        }

        let destinationPath = shellQuote(destination.path)
        let sourcePath = shellQuote(newApp.path)
        let tempPath = shellQuote(tempRoot.path)
        let backupPath = shellQuote(destination.path + ".old")
        let pid = ProcessInfo.processInfo.processIdentifier
        let script = """
        #!/bin/sh
        set -e
        while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
        BACKUP=\(backupPath)-$$
        rm -rf "$BACKUP"
        if [ -d \(destinationPath) ]; then mv \(destinationPath) "$BACKUP"; fi
        /usr/bin/ditto \(sourcePath) \(destinationPath)
        /usr/bin/xattr -dr com.apple.quarantine \(destinationPath) 2>/dev/null || true
        /usr/bin/open \(destinationPath)
        rm -rf "$BACKUP"
        rm -rf \(tempPath)
        """

        let scriptURL = tempRoot.appendingPathComponent("install.sh")
        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [scriptURL.path]
        try process.run()
    }

    private func runProcess(_ path: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardError = pipe
        process.standardOutput = pipe
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let message = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw UpdateError.processFailed(message)
        }
    }

    private func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

private struct GitHubRelease: Decodable {
    let tagName: String
    let name: String?
    let body: String?
    let htmlURL: String
    let assets: [GitHubAsset]?

    private enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case name
        case body
        case htmlURL = "html_url"
        case assets
    }
}

private struct GitHubAsset: Decodable {
    let name: String
    let browserDownloadURL: String

    private enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
    }
}
