import Foundation
import Security

/// Secure Keychain helper for user-supplied API keys stored strictly on-device.
public enum KeychainSecretStore {
    private static let service = "com.faizdev.dashboard.secrets"

    public static func save(_ value: String, account: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            delete(account: account)
            return
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)

        var insertQuery = query
        insertQuery[kSecValueData as String] = data
        insertQuery[kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock] = nil
        insertQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(insertQuery as CFDictionary, nil)
    }

    public static func load(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let str = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !str.isEmpty else {
            return nil
        }
        return str
    }

    public static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

/// Reads external integration configuration from environment, Info.plist, or on-device Keychain without hardcoding secrets.
public enum APIConfiguration {
    private static let youtubeKeychainAccount = "youtube_api_key"
    private static let youtubeProxyKeychainAccount = "youtube_proxy_url"

    public static var youtubeAPIKey: String? {
        if let env = ProcessInfo.processInfo.environment["FAIZDEV_YOUTUBE_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !env.isEmpty {
            return env
        }
        if let plistValue = Bundle.main.object(forInfoDictionaryKey: "FAIZDEV_YOUTUBE_API_KEY") as? String {
            let trimmed = plistValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("$(") {
                return trimmed
            }
        }
        return KeychainSecretStore.load(account: youtubeKeychainAccount)
    }

    public static var youtubeProxyBaseURL: URL? {
        if let env = ProcessInfo.processInfo.environment["FAIZDEV_YOUTUBE_PROXY_URL"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           let url = URL(string: env), !env.isEmpty {
            return url
        }
        if let plistValue = Bundle.main.object(forInfoDictionaryKey: "FAIZDEV_YOUTUBE_PROXY_URL") as? String {
            let trimmed = plistValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("$("), let url = URL(string: trimmed) {
                return url
            }
        }
        if let stored = KeychainSecretStore.load(account: youtubeProxyKeychainAccount),
           let url = URL(string: stored) {
            return url
        }
        return nil
    }

    public static var isYouTubeConfigured: Bool {
        youtubeProxyBaseURL != nil || youtubeAPIKey != nil
    }

    public static var hasKeychainYouTubeAPIKey: Bool {
        KeychainSecretStore.load(account: youtubeKeychainAccount) != nil
    }

    public static var youtubeConfigurationSummary: String {
        if youtubeProxyBaseURL != nil {
            return "Configured via Backend Proxy"
        }
        if hasKeychainYouTubeAPIKey {
            return "Configured in Device Keychain"
        }
        if youtubeAPIKey != nil {
            return "Configured via Local Config"
        }
        return "Not Configured"
    }

    public static func saveYouTubeAPIKeyToKeychain(_ key: String) {
        KeychainSecretStore.save(key, account: youtubeKeychainAccount)
    }

    public static func clearYouTubeAPIKeyFromKeychain() {
        KeychainSecretStore.delete(account: youtubeKeychainAccount)
    }

    public static var spotifyClientID: String? {
        if let plistValue = Bundle.main.object(forInfoDictionaryKey: "FAIZDEV_SPOTIFY_CLIENT_ID") as? String {
            let trimmed = plistValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("$(") {
                return trimmed
            }
        }
        return nil
    }

    public static var isSpotifyAppRemoteConfigured: Bool {
        spotifyClientID != nil
    }
}
