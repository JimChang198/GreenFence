import Foundation

/// 主 App 在前景時送出佇列：Webhook（自訂 JSON）或 Resend（交易型郵件 API）。
enum RestrictionNotifySender {
    static func flushPendingIfNeeded() {
        guard let defs = UserDefaults(suiteName: RestrictionNotifyKeys.appGroupId) else { return }
        guard defs.bool(forKey: RestrictionNotifyKeys.enabled) else { return }

        let pending = RestrictionNotifyQueue.loadPending()
        guard !pending.isEmpty else { return }

        let modeRaw = defs.string(forKey: RestrictionNotifyKeys.deliveryMode) ?? RestrictionNotifyDeliveryMode.webhook.rawValue
        let mode = RestrictionNotifyDeliveryMode(rawValue: modeRaw) ?? .webhook

        switch mode {
        case .webhook:
            sendWebhook(defs: defs, pending: pending)
        case .resend:
            sendResend(defs: defs, pending: pending)
        }
    }

    private static func sendWebhook(defs: UserDefaults, pending: [RestrictionAccessEvent]) {
        let email = (defs.string(forKey: RestrictionNotifyKeys.email) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let hookString = (defs.string(forKey: RestrictionNotifyKeys.webhookURL) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty, let url = URL(string: hookString), let scheme = url.scheme,
              scheme == "https" || scheme == "http" else { return }

        let formatter = ISO8601DateFormatter()
        let bodyLines = pending.map { ev in
            "[\(formatter.string(from: ev.date))] \(ev.kind)：\(ev.title)" + (ev.detail.isEmpty ? "" : " — \(ev.detail)")
        }.joined(separator: "\n")

        let payload: [String: Any] = [
            "to": email,
            "subject": "綠籬：嘗試存取受限制內容",
            "body": "在專注／封鎖進行中，偵測到以下存取嘗試：\n\n\(bodyLines)\n\n（由綠籬 App 傳送）",
            "events": pending.map { [
                "id": $0.id.uuidString,
                "date": formatter.string(from: $0.date),
                "kind": $0.kind,
                "title": $0.title,
                "detail": $0.detail,
            ] },
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = data

        let task = URLSession.shared.dataTask(with: request) { _, response, error in
            guard error == nil, let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return
            }
            DispatchQueue.main.async {
                RestrictionNotifyQueue.savePending([])
            }
        }
        task.resume()
    }

    private static func sendResend(defs: UserDefaults, pending: [RestrictionAccessEvent]) {
        guard let apiKey = ResendAPIKeyKeychain.load()?.trimmingCharacters(in: .whitespacesAndNewlines), !apiKey.isEmpty else { return }
        let to = (defs.string(forKey: RestrictionNotifyKeys.email) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let from = (defs.string(forKey: RestrictionNotifyKeys.resendFromEmail) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !to.isEmpty, !from.isEmpty else { return }

        guard let url = URL(string: "https://api.resend.com/emails") else { return }

        let formatter = ISO8601DateFormatter()
        let bodyLines = pending.map { ev in
            "[\(formatter.string(from: ev.date))] \(ev.kind)：\(ev.title)" + (ev.detail.isEmpty ? "" : " — \(ev.detail)")
        }.joined(separator: "\n")

        let textBody = "在專注／封鎖進行中，偵測到以下存取嘗試：\n\n\(bodyLines)\n\n（由綠籬 App 透過 Resend 傳送）"

        let payload: [String: Any] = [
            "from": from,
            "to": [to],
            "subject": "綠籬：嘗試存取受限制內容",
            "text": textBody,
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: []) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = data

        let task = URLSession.shared.dataTask(with: request) { _, response, error in
            guard error == nil, let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return
            }
            DispatchQueue.main.async {
                RestrictionNotifyQueue.savePending([])
            }
        }
        task.resume()
    }
}
