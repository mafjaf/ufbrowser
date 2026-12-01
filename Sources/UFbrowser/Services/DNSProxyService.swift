import Foundation
import Network
import WebKit

final class DNSProxyService {
    static let shared = DNSProxyService()

    private let lock = NSLock()
    private var proxy: LocalSOCKS5Proxy?
    private var currentPort: UInt16?
    private var currentError: String?

    private init() {}

    var port: UInt16? {
        lock.lock()
        defer { lock.unlock() }
        return currentPort
    }

    var error: String? {
        lock.lock()
        defer { lock.unlock() }
        return currentError
    }

    @discardableResult
    func start(settings: DNSConfig) -> UInt16? {
        stop()
        guard settings.enabled else {
            lock.lock()
            currentError = nil
            lock.unlock()
            return nil
        }

        do {
            let proxy = LocalSOCKS5Proxy()
            let port = try proxy.start(settings: settings)
            lock.lock()
            self.proxy = proxy
            currentPort = port
            currentError = nil
            lock.unlock()
            return port
        } catch {
            lock.lock()
            currentPort = nil
            currentError = error.localizedDescription
            lock.unlock()
            return nil
        }
    }

    func stop() {
        lock.lock()
        let proxy = self.proxy
        self.proxy = nil
        currentPort = nil
        currentError = nil
        lock.unlock()
        proxy?.stop()
    }

    var proxyConfigurations: [ProxyConfiguration] {
        guard let port, let targetPort = NWEndpoint.Port(rawValue: port) else { return [] }
        return [ProxyConfiguration(socksv5Proxy: .hostPort(host: .ipv4(.loopback), port: targetPort))]
    }

    func apply(to store: WKWebsiteDataStore) {
        let configurations = proxyConfigurations
        MainActor.assumeIsolated {
            store.proxyConfigurations = configurations
        }
    }
}
