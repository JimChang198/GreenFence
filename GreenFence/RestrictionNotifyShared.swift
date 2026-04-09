import Foundation

/// 主 App 與 Shield 擴充共用：App Group 鍵與事件佇列（擴充僅能寫入佇列，無法發網路）。
enum RestrictionNotifyKeys {
    static let appGroupId = "group.com.greenfence.appstore"
    static let enabled = "GreenFence.restrictionNotify.enabled"
    static let email = "GreenFence.restrictionNotify.email"
    static let webhookURL = "GreenFence.restrictionNotify.webhookURL"
    static let deliveryMode = "GreenFence.restrictionNotify.deliveryMode"
    static let resendFromEmail = "GreenFence.restrictionNotify.resendFrom"
    /// 主 App 依 Keychain 與欄位維護，供擴充判斷是否可記錄佇列。
    static let resendReady = "GreenFence.restrictionNotify.resendReady"
    static let queue = "GreenFence.restrictionNotify.queue.v1"
}

enum RestrictionNotifyDeliveryMode: String, CaseIterable, Sendable {
    case webhook
    case resend
}

struct RestrictionAccessEvent: Codable, Equatable, Sendable {
    let id: UUID
    let date: Date
    let kind: String
    let title: String
    let detail: String
}

enum RestrictionNotifyQueue {
    private static let throttlePrefix = "GreenFence.restrictionNotify.throttle."
    private static let throttleSeconds: TimeInterval = 45

    /// 擴充內呼叫：若未開啟通知或缺少設定則不記錄；同一對象短時間內重複嘗試會略過。
    static func recordAttemptIfNeeded(kind: String, title: String, detail: String) {
        guard let defs = UserDefaults(suiteName: RestrictionNotifyKeys.appGroupId) else { return }
        guard defs.bool(forKey: RestrictionNotifyKeys.enabled) else { return }
        let email = (defs.string(forKey: RestrictionNotifyKeys.email) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty else { return }

        let modeRaw = defs.string(forKey: RestrictionNotifyKeys.deliveryMode) ?? RestrictionNotifyDeliveryMode.webhook.rawValue
        let mode = RestrictionNotifyDeliveryMode(rawValue: modeRaw) ?? .webhook
        switch mode {
        case .webhook:
            let hook = (defs.string(forKey: RestrictionNotifyKeys.webhookURL) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !hook.isEmpty else { return }
        case .resend:
            guard defs.bool(forKey: RestrictionNotifyKeys.resendReady) else { return }
        }

        let throttleKey = throttlePrefix + kind + "." + title
        let now = Date()
        if let last = defs.object(forKey: throttleKey) as? Date,
           now.timeIntervalSince(last) < throttleSeconds {
            return
        }
        defs.set(now, forKey: throttleKey)

        let event = RestrictionAccessEvent(
            id: UUID(),
            date: now,
            kind: kind,
            title: title,
            detail: detail
        )
        var list = load(defs)
        list.append(event)
        if list.count > 100 {
            list.removeFirst(list.count - 100)
        }
        save(list, defs: defs)
    }

    static func loadPending() -> [RestrictionAccessEvent] {
        guard let defs = UserDefaults(suiteName: RestrictionNotifyKeys.appGroupId) else { return [] }
        return load(defs)
    }

    static func savePending(_ events: [RestrictionAccessEvent]) {
        guard let defs = UserDefaults(suiteName: RestrictionNotifyKeys.appGroupId) else { return }
        save(events, defs: defs)
    }

    private static func load(_ defs: UserDefaults) -> [RestrictionAccessEvent] {
        guard let data = defs.data(forKey: RestrictionNotifyKeys.queue),
              let list = try? JSONDecoder().decode([RestrictionAccessEvent].self, from: data) else { return [] }
        return list
    }

    private static func save(_ list: [RestrictionAccessEvent], defs: UserDefaults) {
        if let data = try? JSONEncoder().encode(list) {
            defs.set(data, forKey: RestrictionNotifyKeys.queue)
        }
    }
}
