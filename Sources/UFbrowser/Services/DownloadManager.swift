import Foundation
import WebKit

final class DownloadManager: NSObject, ObservableObject, WKDownloadDelegate {
    @Published var items: [DownloadItem] = []

    private var itemForDownload: [ObjectIdentifier: UUID] = [:]
    private var downloadForItem: [UUID: WKDownload] = [:]
    private var timers: [UUID: Timer] = [:]

    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        let fileManager = FileManager.default
        let downloadsDirectory = fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser

        let base = (suggestedFilename as NSString).deletingPathExtension
        let ext = (suggestedFilename as NSString).pathExtension
        var candidate = downloadsDirectory.appendingPathComponent(suggestedFilename)
        var index = 1
        while fileManager.fileExists(atPath: candidate.path) {
            let name = ext.isEmpty ? "\(base) (\(index))" : "\(base) (\(index)).\(ext)"
            candidate = downloadsDirectory.appendingPathComponent(name)
            index += 1
        }

        let expected = response.expectedContentLength
        let item = DownloadItem(
            filename: candidate.lastPathComponent,
            urlString: download.originalRequest?.url?.absoluteString ?? "",
            localPath: candidate.path,
            totalBytes: expected > 0 ? expected : 0
        )
        let itemID = item.id

        itemForDownload[ObjectIdentifier(download)] = itemID
        downloadForItem[itemID] = download

        DispatchQueue.main.async {
            self.items.insert(item, at: 0)
        }
        startPolling(itemID: itemID, path: candidate.path, expected: expected)

        completionHandler(candidate)
    }

    func downloadDidFinish(_ download: WKDownload) {
        finish(download, success: true, error: nil)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        finish(download, success: false, error: error)
    }

    func cancel(_ item: DownloadItem) {
        guard let download = downloadForItem[item.id] else { return }
        download.cancel { _ in
            DispatchQueue.main.async {
                if let index = self.items.firstIndex(where: { $0.id == item.id }) {
                    self.items[index].state = .cancelled
                }
            }
        }
    }

    private func startPolling(itemID: UUID, path: String, expected: Int64) {
        let timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            let attributes = try? FileManager.default.attributesOfItem(atPath: path)
            let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
            DispatchQueue.main.async {
                guard let index = self.items.firstIndex(where: { $0.id == itemID }) else { return }
                self.items[index].receivedBytes = size
                if expected > 0 {
                    self.items[index].progress = min(1.0, Double(size) / Double(expected))
                }
            }
        }
        timers[itemID] = timer
    }

    private func finish(_ download: WKDownload, success: Bool, error: Error?) {
        guard let itemID = itemForDownload.removeValue(forKey: ObjectIdentifier(download)) else { return }
        downloadForItem[itemID] = nil
        timers[itemID]?.invalidate()
        timers[itemID] = nil

        DispatchQueue.main.async {
            guard let index = self.items.firstIndex(where: { $0.id == itemID }) else { return }
            if success {
                self.items[index].state = .completed
                self.items[index].progress = 1
                let path = self.items[index].localPath
                let attributes = try? FileManager.default.attributesOfItem(atPath: path)
                let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
                self.items[index].receivedBytes = size
                self.items[index].totalBytes = max(self.items[index].totalBytes, size)
            } else {
                self.items[index].state = .failed
                self.items[index].errorMessage = error?.localizedDescription ?? L10n.tr("Download failed")
            }
        }
    }
}
