import Combine
import Foundation

/// 限制期間通知設定（存於 App Group，供 Shield 擴充讀取）。Resend API Key 僅存鑰匙圈。
@MainActor
final class RestrictionNotifyStore: ObservableObject {
    private let suite: UserDefaults?

    @Published var isEnabled: Bool {
        didSet {
            suite?.set(isEnabled, forKey: RestrictionNotifyKeys.enabled)
        }
    }

    @Published var notifyEmail: String {
        didSet {
            suite?.set(notifyEmail, forKey: RestrictionNotifyKeys.email)
            persistResendReadyFlag()
        }
    }

    @Published var webhookURLString: String {
        didSet {
            suite?.set(webhookURLString, forKey: RestrictionNotifyKeys.webhookURL)
        }
    }

    @Published var deliveryMode: RestrictionNotifyDeliveryMode {
        didSet {
            suite?.set(deliveryMode.rawValue, forKey: RestrictionNotifyKeys.deliveryMode)
            persistResendReadyFlag()
        }
    }

    @Published var resendFromEmail: String {
        didSet {
            suite?.set(resendFromEmail, forKey: RestrictionNotifyKeys.resendFromEmail)
            persistResendReadyFlag()
        }
    }

    /// 使用者正在輸入的新 API Key（儲存後會清空）。
    @Published var resendAPIKeyInput: String = ""

    @Published private(set) var hasResendAPIKeyStored: Bool = false

    init() {
        suite = UserDefaults(suiteName: RestrictionNotifyKeys.appGroupId)
        let keyPresent = !(ResendAPIKeyKeychain.load()?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        isEnabled = suite?.bool(forKey: RestrictionNotifyKeys.enabled) ?? false
        notifyEmail = suite?.string(forKey: RestrictionNotifyKeys.email) ?? ""
        webhookURLString = suite?.string(forKey: RestrictionNotifyKeys.webhookURL) ?? ""
        resendFromEmail = suite?.string(forKey: RestrictionNotifyKeys.resendFromEmail) ?? ""
        if let raw = suite?.string(forKey: RestrictionNotifyKeys.deliveryMode),
           let m = RestrictionNotifyDeliveryMode(rawValue: raw) {
            deliveryMode = m
        } else {
            deliveryMode = .webhook
        }
        hasResendAPIKeyStored = keyPresent
        persistResendReadyFlag()
    }

    func refreshResendKeyState() {
        hasResendAPIKeyStored = !(ResendAPIKeyKeychain.load()?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        persistResendReadyFlag()
    }

    func saveResendAPIKeyFromInput() {
        let t = resendAPIKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        ResendAPIKeyKeychain.save(t)
        resendAPIKeyInput = ""
        refreshResendKeyState()
    }

    func clearResendAPIKey() {
        ResendAPIKeyKeychain.delete()
        refreshResendKeyState()
    }

    private func persistResendReadyFlag() {
        let to = notifyEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let from = resendFromEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let ready: Bool
        if deliveryMode == .resend {
            ready = !to.isEmpty && !from.isEmpty && hasResendAPIKeyStored
        } else {
            ready = false
        }
        suite?.set(ready, forKey: RestrictionNotifyKeys.resendReady)
    }
}
