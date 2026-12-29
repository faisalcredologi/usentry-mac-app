import CryptoKit
import Foundation
import Security

/// Trust-on-first-use for the console's certificate.
/// UniFi consoles ship a self-signed certificate, so the system trust check fails;
/// the leaf certificate's SHA-256 is pinned per host on the first connection and must match afterwards.
enum UniFiTrust {
    enum Decision: Equatable {
        /// The certificate matches the pinned one.
        case accept
        /// No pin yet: accept this certificate and pin it.
        case pin(Data)
        /// The certificate changed since it was pinned, or there is none.
        case refuse
    }

    static let service = "local.usentry.unifi.pins"

    /// SHA-256 of the leaf certificate, or nil when the chain is empty.
    static func digest(of trust: SecTrust) -> Data? {
        guard let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate], let leaf = chain.first else {
            return nil
        }
        return Data(SHA256.hash(data: SecCertificateCopyData(leaf) as Data))
    }

    static func decide(stored: Data?, seen: Data?) -> Decision {
        guard let seen else { return .refuse }
        guard let stored else { return .pin(seen) }
        return stored == seen ? .accept : .refuse
    }

    static func stored(host: String) -> Data? {
        var q = query(host)
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess else { return nil }
        return value as? Data
    }

    static func pin(_ digest: Data, host: String) {
        let changes: [String: Any] = [
            kSecValueData as String: digest,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        if SecItemUpdate(query(host) as CFDictionary, changes as CFDictionary) == errSecItemNotFound {
            var q = query(host).merging(changes) { _, new in new }
            SecItemAdd(q as CFDictionary, nil)
        }
    }

    static func forget(host: String) { SecItemDelete(query(host) as CFDictionary) }

    private static func query(_ host: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: host.lowercased(),
        ]
    }
}

/// Accepts the system-trusted chain, or the console's pinned self-signed certificate.
final class UniFiTrustDelegate: NSObject, URLSessionDelegate {
    private let lock = NSLock()
    private var refusedHost: String?

    /// True once a certificate was refused, so the client can explain the failure.
    var refused: Bool {
        lock.lock()
        defer { lock.unlock() }
        return refusedHost != nil
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
            let trust = challenge.protectionSpace.serverTrust
        else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        var error: CFError?
        if SecTrustEvaluateWithError(trust, &error) {
            completionHandler(.useCredential, URLCredential(trust: trust))
            return
        }
        let host = challenge.protectionSpace.host
        switch UniFiTrust.decide(stored: UniFiTrust.stored(host: host), seen: UniFiTrust.digest(of: trust)) {
        case .accept:
            completionHandler(.useCredential, URLCredential(trust: trust))
        case .pin(let digest):
            UniFiTrust.pin(digest, host: host)
            completionHandler(.useCredential, URLCredential(trust: trust))
        case .refuse:
            lock.lock()
            refusedHost = host
            lock.unlock()
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
}
