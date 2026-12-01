import Foundation
import Network

final class PlainDNSResolver: DNSResolving {
    private let server: String
    private let queue = DispatchQueue(label: "UFbrowser.plain-dns", qos: .utility)

    init?(server: String) {
        let trimmed = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard DNSMessage.isIPAddress(trimmed) else { return nil }
        self.server = trimmed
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
        guard let port = NWEndpoint.Port(rawValue: 53) else {
            completion(.failure(DNSResolverError.invalidServer))
            return
        }

        let connection = NWConnection(host: NWEndpoint.Host(server), port: port, using: .udp)
        var finished = false
        let finish: (Result<[String], Error>) -> Void = { result in
            guard !finished else { return }
            finished = true
            connection.cancel()
            completion(result)
        }

        connection.stateUpdateHandler = { state in
            switch state {
            case .failed(let error), .waiting(let error):
                finish(.failure(error))
            default:
                break
            }
        }
        connection.start(queue: queue)
        connection.send(content: body, completion: .contentProcessed { error in
            if let error {
                finish(.failure(error))
                return
            }
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65535) { data, _, _, error in
                if let error {
                    finish(.failure(error))
                    return
                }
                guard let data else {
                    finish(.failure(DNSResolverError.invalidResponse))
                    return
                }
                do {
                    finish(.success(try DNSMessage.parse(data, type: type)))
                } catch {
                    finish(.failure(error))
                }
            }
        })
        queue.asyncAfter(deadline: .now() + 4) {
            finish(.failure(DNSResolverError.serverFailure))
        }
    }
}
