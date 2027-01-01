import Foundation

/// A file that is encrypted while the watch is locked and is in no backup.
public struct FileVault: Vault {
    private let file: URL

    public init(_ file: URL = .cachesDirectory.appending(path: "month.json")) { self.file = file }

    public func read() -> Data? { try? Data(contentsOf: file) }

    public func write(_ data: Data?) {
        guard let data else {
            try? FileManager.default.removeItem(at: file)
            return
        }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: [.atomic, .completeFileProtection])
    }
}

#if os(watchOS)
/// One item in the keychain of this watch. It is in no backup and never leaves the device.
public struct KeychainVault: Vault {
    private var item: [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: "ir.smartfinance.watch", kSecAttrAccount: "session"]
    }

    public init() {}

    public func read() -> Data? {
        var found: CFTypeRef?
        let query = item.merging([kSecReturnData: true]) { $1 }
        return SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess ? found as? Data : nil
    }

    public func write(_ data: Data?) {
        guard let data else {
            SecItemDelete(item as CFDictionary)
            return
        }
        // An update cannot leave the watch without any token, as deleting and adding could.
        if SecItemUpdate(item as CFDictionary, [kSecValueData: data] as CFDictionary) == errSecItemNotFound {
            let new = item.merging([
                kSecValueData: data, kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            ]) { $1 }
            SecItemAdd(new as CFDictionary, nil)
        }
    }
}
#endif
