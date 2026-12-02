import Foundation

final class BrowserData: ObservableObject {
    @Published var settings: BrowserSettings {
        didSet { scheduleSave("settings.json", settings) }
    }
    @Published var bookmarks: [Bookmark] {
        didSet { scheduleSave("bookmarks.json", bookmarks) }
    }
    @Published var history: [HistoryEntry] {
        didSet { scheduleSave("history.json", history) }
    }

    private var pendingSaves: [String: DispatchWorkItem] = [:]
    private let queue = DispatchQueue(label: "com.ultrafg.ufbrowser.persistence")

    init() {
        settings = JSONFile.load("settings.json", as: BrowserSettings.self, default: BrowserSettings())
        bookmarks = JSONFile.load("bookmarks.json", as: [Bookmark].self, default: [])
        history = JSONFile.load("history.json", as: [HistoryEntry].self, default: [])
    }

    func addHistory(url: URL, title: String) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }
        let displayTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = HistoryEntry(
            title: displayTitle.isEmpty ? (url.host ?? url.absoluteString) : displayTitle,
            urlString: url.absoluteString
        )
        var updated = history
        updated.insert(entry, at: 0)
        if updated.count > 5000 {
            updated = Array(updated.prefix(5000))
        }
        history = updated
    }

    func toggleBookmark(url: URL, title: String) {
        if let index = bookmarks.firstIndex(where: { $0.urlString == url.absoluteString }) {
            bookmarks.remove(at: index)
        } else {
            let displayTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let bookmark = Bookmark(
                title: displayTitle.isEmpty ? (url.host ?? url.absoluteString) : displayTitle,
                urlString: url.absoluteString
            )
            bookmarks.insert(bookmark, at: 0)
        }
    }

    func isBookmarked(_ url: URL?) -> Bool {
        guard let url else { return false }
        return bookmarks.contains { $0.urlString == url.absoluteString }
    }

    func removeBookmark(_ bookmark: Bookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
    }

    func clearBookmarks() {
        bookmarks = []
    }

    func removeHistory(_ entry: HistoryEntry) {
        history.removeAll { $0.id == entry.id }
    }

    func clearHistory() {
        history = []
    }

    private func scheduleSave<T: Encodable>(_ name: String, _ value: T) {
        pendingSaves[name]?.cancel()
        let work = DispatchWorkItem {
            JSONFile.save(value, to: name)
        }
        pendingSaves[name] = work
        queue.asyncAfter(deadline: .now() + 0.4, execute: work)
    }
}
