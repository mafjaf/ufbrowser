import Foundation
import Network

final class DoHResolver: DNSResolving {
    private let url: URL
    private let fallbackToSystem: Bool
    private let session: URLSession

    init?(urlString: String, fallbackToSystem: Bool) {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "https",
              url.host != nil else { return nil }
        self.url = url
        self.fallbackToSystem = fallbackToSystem
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 10
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    func resolve(host: String, completion: @escaping (Result<[String], Error>) -> Void) {
        let trimmed = host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            completion(.failure(DNSResolverError.invalidQuery))
            return
        }
        if DNSMessage.isIPAddress(trimmed) {
            completion(.success([trimmed]))
            return
        }

        let group = DispatchGroup()
        let lock = NSLock()
        var ipv4: [String] = []
        var ipv6: [String] = []
        var firstError: Error?

        group.enter()
        query(host: trimmed, type: 1) { result in
            lock.lock()
            switch result {
            case .success(let values): ipv4 = values
            case .failure(let error): if firstError == nil { firstError = error }
            }
            lock.unlock()
            group.leave()
        }

        group.enter()
        query(host: trimmed, type: 28) { result in
            lock.lock()
            switch result {
            case .success(let values): ipv6 = values
            case .failure(let error): if firstError == nil { firstError = error }
            }
            lock.unlock()
            group.leave()
        }

        group.notify(queue: .global(qos: .utility)) {
            lock.lock()
            let addresses = ipv4 + ipv6
            let error = firstError
            lock.unlock()
            if !addresses.isEmpty {
                completion(.success(addresses))
            } else if self.fallbackToSystem {
                completion(.success([trimmed]))
            } else {
                completion(.failure(error ?? DNSResolverError.noRecords))
            }
        }
    }

    private func query(host: String, type: UInt16, completion: @escaping (Result<[String], Error>) -> Void) {
        guard let body = DNSMessage.query(host: host, type: type) else {
            completion(.failure(DNSResolverError.invalidQuery))
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/dns-message", forHTTPHeaderField: "Content-Type")
        request.setValue("application/dns-message", forHTTPHeaderField: "Accept")
        session.dataTask(with: request) { data, response, error in
            if let error {
                completion(.failure(error))
                return
            }
            guard let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode),
                  let data else {
                completion(.failure(DNSResolverError.invalidResponse))
                return
            }
            do {
                completion(.success(try DNSMessage.parse(data, type: type)))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }
}
