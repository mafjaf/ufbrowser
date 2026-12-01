import Foundation

protocol DNSResolving: AnyObject {
    func resolve(host: String, completion: @escaping (Result<[String], Error>) -> Void)
}

enum DNSResolverError: LocalizedError {
    case invalidURL
    case invalidServer
    case invalidQuery
    case invalidResponse
    case serverFailure
    case noRecords

    var errorDescription: String? {
        switch self {
        case .invalidURL: return L10n.tr("Invalid DoH URL.")
        case .invalidServer: return L10n.tr("Invalid DNS server IP.")
        case .invalidQuery: return L10n.tr("Invalid DNS query.")
        case .invalidResponse: return L10n.tr("Invalid DNS response.")
        case .serverFailure: return L10n.tr("The DNS server returned an error.")
        case .noRecords: return L10n.tr("No DNS records were returned.")
        }
    }
}
