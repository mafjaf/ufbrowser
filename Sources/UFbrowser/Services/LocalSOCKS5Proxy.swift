import Foundation
import Network
import Darwin

enum LocalSOCKS5ProxyError: LocalizedError {
    case invalidDoHURL
    case invalidServer
    case listenerFailed
    case noPort

    var errorDescription: String? {
        switch self {
        case .invalidDoHURL: return L10n.tr("The DoH URL is invalid. Use an HTTPS URL.")
        case .invalidServer: return L10n.tr("The DNS server IP is invalid.")
        case .listenerFailed: return L10n.tr("The local DNS proxy could not start.")
        case .noPort: return L10n.tr("The local DNS proxy did not receive a port.")
        }
    }
}

final class LocalSOCKS5Proxy {
    private let queue = DispatchQueue(label: "UFbrowser.socks5", qos: .utility)
    private let lock = NSLock()
    private var listener: NWListener?
    private var resolver: DNSResolving?
    private var activeConnections: [ObjectIdentifier: SOCKS5Connection] = [:]

    func start(settings: DNSConfig) throws -> UInt16 {
        let resolver: DNSResolving
        switch settings.mode {
        case .plain:
            guard let plain = PlainDNSResolver(server: settings.server) else {
                throw LocalSOCKS5ProxyError.invalidServer
            }
            resolver = plain
        case .doh:
            guard let doh = DoHResolver(urlString: settings.dohURL, fallbackToSystem: settings.fallbackToSystem) else {
                throw LocalSOCKS5ProxyError.invalidDoHURL
            }
            resolver = doh
        }

        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        let listener = try NWListener(using: parameters, on: .any)
        let semaphore = DispatchSemaphore(value: 0)
        let startState = ProxyStartState()

        listener.stateUpdateHandler = { state in
            switch state {
            case .ready:
                semaphore.signal()
            case .failed(let error):
                startState.setError(error)
                semaphore.signal()
            case .cancelled:
                semaphore.signal()
            default:
                break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            self?.accept(connection)
        }
        listener.start(queue: queue)

        if semaphore.wait(timeout: .now() + 3) == .timedOut {
            listener.cancel()
            throw LocalSOCKS5ProxyError.listenerFailed
        }
        if let error = startState.error {
            listener.cancel()
            throw error
        }
        guard let port = listener.port?.rawValue else {
            listener.cancel()
            throw LocalSOCKS5ProxyError.noPort
        }

        self.listener = listener
        self.resolver = resolver
        return port
    }

    func stop() {
        lock.lock()
        let listener = self.listener
        let connections = Array(activeConnections.values)
        self.listener = nil
        self.resolver = nil
        activeConnections.removeAll()
        lock.unlock()
        listener?.cancel()
        connections.forEach { $0.close() }
    }

    private func accept(_ connection: NWConnection) {
        guard let resolver else {
            connection.cancel()
            return
        }
        let id = ObjectIdentifier(connection)
        let client = SOCKS5Connection(client: connection, resolver: resolver, queue: queue)
        client.onClose = { [weak self] in
            self?.remove(id)
        }
        lock.lock()
        activeConnections[id] = client
        lock.unlock()
        client.start()
    }

    private func remove(_ id: ObjectIdentifier) {
        lock.lock()
        activeConnections.removeValue(forKey: id)
        lock.unlock()
    }
}

private final class ProxyStartState {
    private let lock = NSLock()
    private var storedError: Error?

    var error: Error? {
        lock.lock()
        defer { lock.unlock() }
        return storedError
    }

    func setError(_ error: Error) {
        lock.lock()
        storedError = error
        lock.unlock()
    }
}

private final class SOCKS5Connection {
    private let client: NWConnection
    private let resolver: DNSResolving
    private let queue: DispatchQueue
    private let lock = NSLock()
    private var remote: NWConnection?
    private var buffer = Data()
    private var closed = false
    var onClose: (() -> Void)?

    init(client: NWConnection, resolver: DNSResolving, queue: DispatchQueue) {
        self.client = client
        self.resolver = resolver
        self.queue = queue
    }

    func start() {
        client.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled:
                self?.close()
            default:
                break
            }
        }
        client.start(queue: queue)
        readGreeting()
    }

    func close() {
        lock.lock()
        guard !closed else {
            lock.unlock()
            return
        }
        closed = true
        let client = self.client
        let remote = self.remote
        self.remote = nil
        let handler = onClose
        onClose = nil
        lock.unlock()
        client.cancel()
        remote?.cancel()
        handler?()
    }

    private func readGreeting() {
        readExact(2) { [weak self] data in
            guard let self, let data, data.count == 2, data[0] == 5 else {
                self?.close()
                return
            }
            self.readExact(Int(data[1])) { methods in
                guard methods != nil else {
                    self.close()
                    return
                }
                self.client.send(content: Data([5, 0]), completion: .contentProcessed { [weak self] error in
                    if error != nil {
                        self?.close()
                    } else {
                        self?.readRequest()
                    }
                })
            }
        }
    }

    private func readRequest() {
        readExact(4) { [weak self] header in
            guard let self, let header, header.count == 4, header[0] == 5 else {
                self?.close()
                return
            }
            guard header[1] == 1 else {
                self.sendReply(7)
                return
            }
            switch header[3] {
            case 1:
                self.readExact(4) { address in
                    guard let address, address.count == 4 else {
                        self.close()
                        return
                    }
                    self.readPort(host: "\(address[0]).\(address[1]).\(address[2]).\(address[3])")
                }
            case 3:
                self.readExact(1) { lengthData in
                    guard let lengthData, lengthData.count == 1 else {
                        self.close()
                        return
                    }
                    self.readExact(Int(lengthData[0])) { hostData in
                        guard let hostData else {
                            self.close()
                            return
                        }
                        self.readPort(host: String(decoding: hostData, as: UTF8.self))
                    }
                }
            case 4:
                self.readExact(16) { address in
                    guard let address, address.count == 16 else {
                        self.close()
                        return
                    }
                    var ipv6 = in6_addr()
                    withUnsafeMutableBytes(of: &ipv6) { destination in
                        destination.copyBytes(from: address)
                    }
                    var buffer = [CChar](repeating: 0, count: Int(INET6_ADDRSTRLEN))
                    if inet_ntop(AF_INET6, &ipv6, &buffer, socklen_t(INET6_ADDRSTRLEN)) != nil {
                        self.readPort(host: String(cString: buffer))
                    } else {
                        self.sendReply(8)
                    }
                }
            default:
                self.sendReply(8)
            }
        }
    }

    private func readPort(host: String) {
        readExact(2) { [weak self] data in
            guard let self, let data, data.count == 2 else {
                self?.close()
                return
            }
            let port = UInt16(data[0]) << 8 | UInt16(data[1])
            self.resolver.resolve(host: host) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let addresses):
                    self.attempt(addresses, index: 0, port: port)
                case .failure:
                    self.sendReply(4)
                }
            }
        }
    }

    private func attempt(_ addresses: [String], index: Int, port: UInt16) {
        guard index < addresses.count else {
            sendReply(5)
            return
        }
        guard let targetPort = NWEndpoint.Port(rawValue: port) else {
            sendReply(1)
            return
        }

        let connection = NWConnection(host: NWEndpoint.Host(addresses[index]), port: targetPort, using: .tcp)
        remote = connection
        var settled = false
        let timeout = DispatchWorkItem { [weak self] in
            guard let self, !settled else { return }
            settled = true
            connection.cancel()
            self.remote = nil
            self.attempt(addresses, index: index + 1, port: port)
        }

        connection.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                guard !settled else { return }
                settled = true
                timeout.cancel()
                self.sendSuccess()
            case .failed:
                guard !settled else {
                    self.close()
                    return
                }
                settled = true
                timeout.cancel()
                connection.cancel()
                self.remote = nil
                self.attempt(addresses, index: index + 1, port: port)
            case .cancelled:
                break
            default:
                break
            }
        }
        queue.asyncAfter(deadline: .now() + 10, execute: timeout)
        connection.start(queue: queue)
    }

    private func sendSuccess() {
        client.send(content: Data([5, 0, 0, 1, 0, 0, 0, 0, 0, 0]), completion: .contentProcessed { [weak self] error in
            if error != nil {
                self?.close()
            } else {
                self?.startRelay()
            }
        })
    }

    private func sendReply(_ code: UInt8) {
        let data = Data([5, code, 0, 1, 0, 0, 0, 0, 0, 0])
        client.send(content: data, completion: .contentProcessed { [weak self] _ in
            self?.close()
        })
    }

    private func startRelay() {
        guard let remote else {
            close()
            return
        }
        pump(from: client, to: remote)
        pump(from: remote, to: client)
    }

    private func pump(from source: NWConnection, to target: NWConnection) {
        source.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self, !self.isClosed else { return }
            if let data, !data.isEmpty {
                target.send(content: data, completion: .contentProcessed { [weak self] sendError in
                    guard let self, !self.isClosed else { return }
                    if sendError != nil {
                        self.close()
                    } else {
                        self.pump(from: source, to: target)
                    }
                })
            } else if isComplete || error != nil {
                self.close()
            } else {
                self.pump(from: source, to: target)
            }
        }
    }

    private func readExact(_ count: Int, completion: @escaping (Data?) -> Void) {
        if buffer.count >= count {
            let value = Data(buffer.prefix(count))
            buffer.removeFirst(count)
            completion(value)
            return
        }
        client.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self, !self.isClosed else { return }
            if let data, !data.isEmpty {
                self.buffer.append(data)
            }
            if self.buffer.count >= count {
                let value = Data(self.buffer.prefix(count))
                self.buffer.removeFirst(count)
                completion(value)
            } else if isComplete || error != nil {
                completion(nil)
            } else {
                self.readExact(count, completion: completion)
            }
        }
    }

    private var isClosed: Bool {
        lock.lock()
        defer { lock.unlock() }
        return closed
    }
}
