import Foundation
import SwiftUI

@MainActor
final class FocusSessionStore: ObservableObject {
    @Published private(set) var activeSession: ActiveFocusSession?
    @Published private(set) var scheduledSessions: [ScheduledFocusItem] = []
    @Published private(set) var recurringRules: [RecurringFocusRule] = []

    private let keyActive = "GreenFence.focus.active.v1"
    private let keyScheduled = "GreenFence.focus.scheduled.v1"
    private let keyRecurring = "GreenFence.focus.recurring.v1"

    private let blocklists: BlocklistStore

    init(blocklists: BlocklistStore) {
        self.blocklists = blocklists
        load()
        processScheduledTriggers()
        syncShieldWithActiveSession()
    }

    func blocklistName(for id: UUID, store: BlocklistStore) -> String {
        store.blocklist(id: id)?.name ?? L10n.t("blocklist_deleted")
    }

    /// 立即開始；若已有進行中時段會被取代。
    func startNow(name: String, blocklistId: UUID, endsAt: Date) {
        let session = ActiveFocusSession(
            id: UUID(),
            name: name,
            blocklistId: blocklistId,
            startedAt: Date(),
            endsAt: endsAt
        )
        activeSession = session
        persist()
        syncShieldWithActiveSession()
    }

    func endActiveSession() {
        activeSession = nil
        persist()
        FocusShieldService.clearShield()
    }

    /// 倒數結束時由畫面呼叫，清除已過期的進行中時段。
    func endActiveSessionIfExpired() {
        guard let s = activeSession, s.endsAt <= Date() else { return }
        activeSession = nil
        persist()
        FocusShieldService.clearShield()
    }

    func scheduleLater(name: String, blocklistId: UUID, fireAt: Date, durationMinutes: Int) {
        let item = ScheduledFocusItem(
            id: UUID(),
            name: name,
            blocklistId: blocklistId,
            fireAt: fireAt,
            durationMinutes: durationMinutes
        )
        var list = scheduledSessions
        list.append(item)
        list.sort { $0.fireAt < $1.fireAt }
        scheduledSessions = list
        persist()
    }

    func deleteScheduled(id: UUID) {
        scheduledSessions.removeAll { $0.id == id }
        persist()
    }

    func addRecurringRule(_ rule: RecurringFocusRule) {
        var list = recurringRules
        list.append(rule)
        list.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        recurringRules = list
        persist()
        processScheduledTriggers()
    }

    func updateRecurring(_ rule: RecurringFocusRule) {
        guard let i = recurringRules.firstIndex(where: { $0.id == rule.id }) else { return }
        recurringRules[i] = rule
        persist()
        processScheduledTriggers()
    }

    func deleteRecurring(id: UUID) {
        recurringRules.removeAll { $0.id == id }
        persist()
    }

    func toggleRecurring(id: UUID) {
        guard let i = recurringRules.firstIndex(where: { $0.id == id }) else { return }
        var list = recurringRules
        list[i].isEnabled.toggle()
        recurringRules = list
        persist()
        processScheduledTriggers()
    }

    /// 自今天起算 7 天內（含今天）尚未結束的排程：一次性＋重複規則展開。
    func weekScheduleEntries(referenceNow now: Date = Date()) -> [WeekScheduleEntry] {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        guard let weekEndExclusive = cal.date(byAdding: .day, value: 7, to: todayStart) else { return [] }

        var entries: [WeekScheduleEntry] = []

        for item in scheduledSessions {
            let end = item.fireAt.addingTimeInterval(TimeInterval(item.durationMinutes * 60))
            guard item.fireAt >= todayStart, item.fireAt < weekEndExclusive, end > now else { continue }
            entries.append(WeekScheduleEntry(
                id: "once-\(item.id.uuidString)",
                start: item.fireAt,
                end: end,
                name: item.name,
                blocklistId: item.blocklistId,
                source: .oneTime
            ))
        }

        for dayOffset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: dayOffset, to: todayStart) else { continue }
            let weekday = cal.component(.weekday, from: day)
            for rule in recurringRules where rule.isEnabled && rule.weekdays.contains(weekday) {
                guard let start = cal.date(bySettingHour: rule.hour, minute: rule.minute, second: 0, of: day) else { continue }
                let end = start.addingTimeInterval(TimeInterval(rule.durationMinutes * 60))
                guard end > now else { continue }
                entries.append(WeekScheduleEntry(
                    id: "rec-\(rule.id.uuidString)-\(Int(start.timeIntervalSince1970))",
                    start: start,
                    end: end,
                    name: rule.name,
                    blocklistId: rule.blocklistId,
                    source: .recurring
                ))
            }
        }

        entries.sort { $0.start < $1.start }
        return entries
    }

    /// 啟動時、回到前景或計時觸發：結束已過期的專注、刪除已錯過的排程、將「現在應在進行中」的排程轉成進行中並套用封鎖。
    func processScheduledTriggers() {
        let now = Date()

        if let s = activeSession, s.endsAt <= now {
            activeSession = nil
            persist()
            FocusShieldService.clearShield()
        }

        // 刪除整段都已過去的排程（開始與結束皆早於現在，視為錯過）
        var list = scheduledSessions
        list.removeAll { item in
            let end = item.fireAt.addingTimeInterval(TimeInterval(item.durationMinutes * 60))
            return end <= now
        }
        if list.count != scheduledSessions.count {
            scheduledSessions = list
            persist()
        }

        guard activeSession == nil else { return }

        processRecurringWindowIfNeeded(now: now)

        guard activeSession == nil else { return }

        let candidates = scheduledSessions
            .filter { item in
                let end = item.fireAt.addingTimeInterval(TimeInterval(item.durationMinutes * 60))
                return item.fireAt <= now && end > now
            }
            .sorted { $0.fireAt < $1.fireAt }

        guard let item = candidates.first else { return }

        let end = item.fireAt.addingTimeInterval(TimeInterval(item.durationMinutes * 60))
        activeSession = ActiveFocusSession(
            id: UUID(),
            name: item.name,
            blocklistId: item.blocklistId,
            startedAt: item.fireAt,
            endsAt: end
        )
        scheduledSessions.removeAll { $0.id == item.id }
        persist()
        syncShieldWithActiveSession()
    }

    private func syncShieldWithActiveSession() {
        guard let session = activeSession,
              let blocklist = blocklists.blocklist(id: session.blocklistId) else {
            FocusShieldService.clearShield()
            return
        }
        Task { await FocusShieldService.applyShield(for: blocklist) }
    }

    /// 若目前落在某條啟用中重複規則的時間窗內，且本時段尚未自動開過專注，則開始專注並套用封鎖。
    private func processRecurringWindowIfNeeded(now: Date) {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: now)

        let sorted = recurringRules
            .filter { $0.isEnabled && $0.weekdays.contains(weekday) }
            .sorted { a, b in
                if a.hour != b.hour { return a.hour < b.hour }
                if a.minute != b.minute { return a.minute < b.minute }
                return a.name.localizedStandardCompare(b.name) == .orderedAscending
            }

        for rule in sorted {
            guard let start = cal.date(bySettingHour: rule.hour, minute: rule.minute, second: 0, of: now) else { continue }
            let end = start.addingTimeInterval(TimeInterval(rule.durationMinutes * 60))
            guard now >= start, now < end else { continue }

            let firedKey = Self.recurringFiredStorageKey(ruleId: rule.id, occurrenceStart: start)
            if UserDefaults.standard.bool(forKey: firedKey) { continue }

            let session = ActiveFocusSession(
                id: UUID(),
                name: rule.name,
                blocklistId: rule.blocklistId,
                startedAt: start,
                endsAt: end
            )
            activeSession = session
            UserDefaults.standard.set(true, forKey: firedKey)
            persist()
            syncShieldWithActiveSession()
            return
        }
    }

    private static func recurringFiredStorageKey(ruleId: UUID, occurrenceStart: Date) -> String {
        let cal = Calendar.current
        let c = cal.dateComponents([.year, .month, .day], from: occurrenceStart)
        let day = "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
        return "GreenFence.focus.recurringFired.\(ruleId.uuidString).\(day)"
    }

    /// 「排程」分頁 Tab 角標：有進行中專注時顯示。
    var scheduleTabBadgeCount: Int {
        activeSession != nil ? 1 : 0
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: keyActive),
           let s = try? JSONDecoder().decode(ActiveFocusSession.self, from: data) {
            activeSession = s
        }
        if let data = UserDefaults.standard.data(forKey: keyScheduled),
           let list = try? JSONDecoder().decode([ScheduledFocusItem].self, from: data) {
            scheduledSessions = list.sorted { $0.fireAt < $1.fireAt }
        }
        if let data = UserDefaults.standard.data(forKey: keyRecurring),
           let list = try? JSONDecoder().decode([RecurringFocusRule].self, from: data) {
            recurringRules = list
        }
    }

    private func persist() {
        if let s = activeSession, let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: keyActive)
        } else {
            UserDefaults.standard.removeObject(forKey: keyActive)
        }
        if let data = try? JSONEncoder().encode(scheduledSessions) {
            UserDefaults.standard.set(data, forKey: keyScheduled)
        }
        if let data = try? JSONEncoder().encode(recurringRules) {
            UserDefaults.standard.set(data, forKey: keyRecurring)
        }
    }
}
