import Foundation

struct SessionTab: Codable, Equatable {
    var urlString: String?
    var title: String
}

struct SessionSnapshot: Codable, Equatable {
    var version: Int = 1
    var tabs: [SessionTab]
    var selectedIndex: Int
    var savedAt: Date = Date()
}

enum SessionStore {
    static let fileName = "session.json"

    static func load() -> SessionSnapshot? {
        let url = JSONFile.supportDirectory.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let snapshot = try? decoder.decode(SessionSnapshot.self, from: data),
              snapshot.version == 1,
              !snapshot.tabs.isEmpty,
              snapshot.tabs.contains(where: { hasRestorableURL($0.urlString) })
        else {
            return nil
        }
        return snapshot
    }

    static func save(_ snapshot: SessionSnapshot) {
        JSONFile.save(snapshot, to: fileName)
    }

    private static func hasRestorableURL(_ value: String?) -> Bool {
        guard let value, !value.isEmpty, value != "about:blank" else { return false }
        guard let url = URL(string: value), let scheme = url.scheme?.lowercased() else { return false }
        return ["http", "https", "file", "data"].contains(scheme)
    }
}
