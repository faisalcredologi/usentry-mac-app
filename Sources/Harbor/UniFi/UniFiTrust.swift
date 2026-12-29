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

    // Pins are not secrets: keep them in a 0600 file so an ad-hoc rebuild does not trigger a
    // Keychain prompt for every new app signature.
    private static var pinsFile: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("uSentry", isDirectory: true)
            .appendingPathComponent("pins.json")
    }

    private static func loadPins() -> [String: String] {
        guard let data = try? Data(contentsOf: pinsFile),
            let map = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return map
    }

    private static func savePins(_ map: [String: String]) {
        let dir = pinsFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(
            at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        guard let data = try? JSONEncoder().encode(map) else { return }
        try? data.write(to: pinsFile, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: pinsFile.path)
    }

    static func stored(host: String) -> Data? {
        loadPins()[host.lowercased()].flatMap { Data(base64Encoded: $0) }
    }

    static func pin(_ digest: Data, host: String) {
        var map = loadPins()
        map[host.lowercased()] = digest.base64EncodedString()
        savePins(map)
    }

    static func forget(host: String) {
        var map = loadPins()
        map.removeValue(forKey: host.lowercased())
        savePins(map)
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
