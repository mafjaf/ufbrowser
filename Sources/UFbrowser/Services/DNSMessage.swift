import Foundation
import Darwin

enum DNSMessage {
    static func query(host: String, type: UInt16) -> Data? {
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard !labels.isEmpty else { return nil }
        var data = Data()
        data.appendBE(UInt16.random(in: 0...UInt16.max))
        data.appendBE(UInt16(0x0100))
        data.appendBE(UInt16(1))
        data.appendBE(UInt16(0))
        data.appendBE(UInt16(0))
        data.appendBE(UInt16(0))
        for label in labels {
            let utf8 = Array(label.utf8)
            guard !utf8.isEmpty, utf8.count <= 63 else { return nil }
            data.append(UInt8(utf8.count))
            data.append(contentsOf: utf8)
        }
        data.append(0)
        data.appendBE(type)
        data.appendBE(UInt16(1))
        return data
    }

    static func parse(_ data: Data, type: UInt16) throws -> [String] {
        let bytes = [UInt8](data)
        guard bytes.count >= 12 else { throw DNSResolverError.invalidResponse }
        let flags = read16(bytes, 2)
        guard flags & 0x000F == 0 else { throw DNSResolverError.serverFailure }
        let questionCount = Int(read16(bytes, 4))
        let answerCount = Int(read16(bytes, 6))
        var offset = 12
        for _ in 0..<questionCount {
            offset = try skipName(bytes, offset)
            guard offset + 4 <= bytes.count else { throw DNSResolverError.invalidResponse }
            offset += 4
        }
        var results: [String] = []
        for _ in 0..<answerCount {
            offset = try skipName(bytes, offset)
            guard offset + 10 <= bytes.count else { throw DNSResolverError.invalidResponse }
            let recordType = read16(bytes, offset)
            let length = Int(read16(bytes, offset + 8))
            offset += 10
            guard offset + length <= bytes.count else { throw DNSResolverError.invalidResponse }
            if recordType == type {
                if recordType == 1, length == 4 {
                    results.append("\(bytes[offset]).\(bytes[offset + 1]).\(bytes[offset + 2]).\(bytes[offset + 3])")
                } else if recordType == 28, length == 16 {
                    var address = in6_addr()
                    withUnsafeMutableBytes(of: &address) { destination in
                        destination.copyBytes(from: bytes[offset..<(offset + 16)])
                    }
                    var buffer = [CChar](repeating: 0, count: Int(INET6_ADDRSTRLEN))
                    if inet_ntop(AF_INET6, &address, &buffer, socklen_t(INET6_ADDRSTRLEN)) != nil {
                        results.append(String(cString: buffer))
                    }
                }
            }
            offset += length
        }
        return results
    }

    static func isIPAddress(_ value: String) -> Bool {
        var ipv4 = in_addr()
        if inet_pton(AF_INET, value, &ipv4) == 1 { return true }
        var ipv6 = in6_addr()
        return inet_pton(AF_INET6, value, &ipv6) == 1
    }

    private static func skipName(_ bytes: [UInt8], _ start: Int) throws -> Int {
        var offset = start
        while offset < bytes.count {
            let length = Int(bytes[offset])
            if length == 0 { return offset + 1 }
            if (length & 0xC0) == 0xC0 {
                guard offset + 2 <= bytes.count else { throw DNSResolverError.invalidResponse }
                return offset + 2
            }
            offset += 1 + length
        }
        throw DNSResolverError.invalidResponse
    }

    private static func read16(_ bytes: [UInt8], _ offset: Int) -> UInt16 {
        (UInt16(bytes[offset]) << 8) | UInt16(bytes[offset + 1])
    }
}

private extension Data {
    mutating func appendBE(_ value: UInt16) {
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8(value & 0xFF))
    }
}
