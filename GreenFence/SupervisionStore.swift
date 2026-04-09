import Combine
import CryptoKit
import Foundation

/// 監管密碼：用於手動終止專注時段與顯示隱藏之結束按鈕。密碼僅以雜湊＋鹽值儲存於本機。
@MainActor
final class SupervisionStore: ObservableObject {
    private static let keySalt = "GreenFence.supervision.salt.v1"
    private static let keyHash = "GreenFence.supervision.sha256.v1"
    private static let keyHideEndButton = "GreenFence.supervision.hideEndButton.v1"

    @Published private(set) var hasPassword: Bool

    /// 開啟後，「排程」頁不顯示結束按鈕，直到輸入監管密碼暫時顯示。
    @Published var hideEndSessionButton: Bool {
        didSet {
            UserDefaults.standard.set(hideEndSessionButton, forKey: Self.keyHideEndButton)
        }
    }

    init() {
        let defaults = UserDefaults.standard
        hideEndSessionButton = defaults.bool(forKey: Self.keyHideEndButton)
        hasPassword = SupervisionStore.loadHash(from: defaults) != nil
    }

    func setPassword(_ password: String) {
        let defaults = UserDefaults.standard
        let salt: Data
        if let existing = defaults.data(forKey: Self.keySalt), !existing.isEmpty {
            salt = existing
        } else {
            salt = Data((0..<16).map { _ in UInt8.random(in: 0...255) })
            defaults.set(salt, forKey: Self.keySalt)
        }
        let digest = Self.hash(password: password, salt: salt)
        defaults.set(digest, forKey: Self.keyHash)
        hasPassword = true
    }

    func verifyPassword(_ password: String) -> Bool {
        guard let stored = SupervisionStore.loadHash(from: UserDefaults.standard) else { return false }
        guard let salt = UserDefaults.standard.data(forKey: Self.keySalt) else { return false }
        let candidate = Self.hash(password: password, salt: salt)
        return stored.count == candidate.count && stored.elementsEqual(candidate)
    }

    private static func loadHash(from defaults: UserDefaults) -> Data? {
        guard let data = defaults.data(forKey: Self.keyHash), !data.isEmpty else { return nil }
        return data
    }

    private static func hash(password: String, salt: Data) -> Data {
        var combined = Data(password.utf8)
        combined.append(salt)
        return Data(SHA256.hash(data: combined))
    }
}
