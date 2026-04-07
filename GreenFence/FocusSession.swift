import Foundation

/// 目前正在進行的專注時段（本機狀態，之後可接 DeviceActivity）。
struct ActiveFocusSession: Codable, Identifiable, Equatable, Hashable {
    var id: UUID
    var name: String
    var blocklistId: UUID
    var startedAt: Date
    var endsAt: Date
}

/// 稍後開始的排程。
struct ScheduledFocusItem: Codable, Identifiable, Equatable, Hashable {
    var id: UUID
    var name: String
    var blocklistId: UUID
    /// 預計開始時間
    var fireAt: Date
    /// 持續分鐘數
    var durationMinutes: Int
}

/// 每週重複規則。`weekdays` 使用 `Calendar` 的 weekday：1=星期日 … 7=星期六。
struct RecurringFocusRule: Codable, Identifiable, Equatable, Hashable {
    var id: UUID
    var name: String
    var blocklistId: UUID
    var weekdays: [Int]
    var hour: Int
    var minute: Int
    var durationMinutes: Int
    var isEnabled: Bool
}

enum FocusSessionFormatting {
    static func remainingCountdown(until end: Date, from now: Date = Date()) -> String {
        let s = max(0, end.timeIntervalSince(now))
        let total = Int(s.rounded(.down))
        let h = total / 3600
        let m = (total % 3600) / 60
        let sec = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, sec)
        }
        return String(format: "%d:%02d", m, sec)
    }

    static func durationLabel(minutes: Int) -> String {
        if minutes >= 60, minutes % 60 == 0 {
            let h = minutes / 60
            return h == 1 ? "1 小時" : "\(h) 小時"
        }
        if minutes >= 60 {
            let h = minutes / 60
            let m = minutes % 60
            return m == 0 ? "\(h) 小時" : "\(h) 小時 \(m) 分"
        }
        return "\(minutes) 分鐘"
    }
}
