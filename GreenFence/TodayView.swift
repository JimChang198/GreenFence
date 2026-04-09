import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject private var focusStore: FocusSessionStore
    @EnvironmentObject private var blocklistStore: BlocklistStore
    @EnvironmentObject private var supervision: SupervisionStore

    @State private var showEndPasswordSheet = false
    @State private var showRevealPasswordSheet = false
    @State private var showNeedPasswordSetupAlert = false
    /// 當「隱藏結束按鈕」開啟時，驗證通過後僅在本次進行中時段顯示結束按鈕。
    @State private var endButtonRevealedForSession = false

    private var weekEntries: [WeekScheduleEntry] {
        focusStore.weekScheduleEntries()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(l10n: "schedule_title")
                            .font(.title.bold())
                            .foregroundStyle(GFTheme.forestGreen)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)

                        if let active = focusStore.activeSession {
                            activeSessionCard(active)
                        } else {
                            emptyStateCard
                        }

                        weekScheduleSection
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                focusStore.processScheduledTriggers()
            }
            .onChange(of: focusStore.activeSession?.id) { _, _ in
                endButtonRevealedForSession = false
            }
            .sheet(isPresented: $showEndPasswordSheet) {
                SupervisionPasswordSheet(title: L10n.t("password_end_focus")) { pw in
                    guard supervision.verifyPassword(pw) else { return false }
                    focusStore.endActiveSession()
                    return true
                }
            }
            .sheet(isPresented: $showRevealPasswordSheet) {
                SupervisionPasswordSheet(title: L10n.t("password_show_end_button")) { pw in
                    guard supervision.verifyPassword(pw) else { return false }
                    endButtonRevealedForSession = true
                    return true
                }
            }
            .alert(L10n.t("password_required_title"), isPresented: $showNeedPasswordSetupAlert) {
                Button(L10n.t("common_ok"), role: .cancel) {}
            } message: {
                Text(L10n.t("password_required_message"))
            }
        }
    }

    private var emptyStateCard: some View {
        GFCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(l10n: "schedule_empty_active")
                    .font(.headline)
                    .foregroundStyle(GFTheme.titleText)
                Text(l10n: "schedule_empty_hint")
                    .font(.subheadline)
                    .foregroundStyle(GFTheme.secondaryLabel)
            }
            .padding(20)
        }
        .padding(.horizontal)
    }

    private var weekScheduleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(l10n: "schedule_week_section")
                .font(.headline)
                .foregroundStyle(GFTheme.titleText)
                .padding(.horizontal)

            if weekEntries.isEmpty {
                GFCard {
                    Text(l10n: "schedule_week_empty")
                        .font(.subheadline)
                        .foregroundStyle(GFTheme.secondaryLabel)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                }
                .padding(.horizontal)
            } else {
                ForEach(weekEntries) { entry in
                    weekScheduleRow(entry)
                }
            }
        }
    }

    private func weekScheduleRow(_ entry: WeekScheduleEntry) -> some View {
        GFCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(entry.name)
                    .font(.headline)
                    .foregroundStyle(GFTheme.titleText)

                Text(weekScheduleTimeRange(entry))
                    .font(.subheadline)
                    .foregroundStyle(GFTheme.mutedGreen)

                Text(String(format: L10n.t("schedule_blocklist_prefix"), focusStore.blocklistName(for: entry.blocklistId, store: blocklistStore)))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Text(L10n.t(entry.source.localizationKey))
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(GFTheme.pillBackground)
                        .foregroundStyle(GFTheme.mutedGreen)
                        .clipShape(Capsule())
                    Text(FocusSessionFormatting.durationLabel(minutes: Int(entry.end.timeIntervalSince(entry.start) / 60)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .padding(.horizontal)
    }

    private func weekScheduleTimeRange(_ entry: WeekScheduleEntry) -> String {
        let df = DateFormatter()
        df.locale = .current
        df.dateStyle = .medium
        df.timeStyle = .none
        let weekday = DateFormatter()
        weekday.locale = .current
        weekday.dateFormat = "EEE"
        let tf = DateFormatter()
        tf.locale = .current
        tf.dateStyle = .none
        tf.timeStyle = .short
        let day = df.string(from: entry.start)
        let weekdayStr = weekday.string(from: entry.start)
        let t0 = tf.string(from: entry.start)
        let t1 = tf.string(from: entry.end)
        return String(format: L10n.t("week_time_range_format"), day, weekdayStr, t0, t1)
    }

    private func activeSessionCard(_ active: ActiveFocusSession) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            GFCard {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: "timer")
                            .foregroundStyle(GFTheme.forestGreen)
                        Text(l10n: "schedule_in_progress")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(GFTheme.forestGreen)
                        Spacer()
                    }

                    Text(active.name)
                        .font(.title3.bold())
                        .foregroundStyle(GFTheme.titleText)

                    Text(focusStore.blocklistName(for: active.blocklistId, store: blocklistStore))
                        .font(.subheadline)
                        .foregroundStyle(GFTheme.mutedGreen)

                    Text(FocusSessionFormatting.remainingCountdown(until: active.endsAt, from: context.date))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(GFTheme.forestGreen)

                    sessionEndControls
                }
                .padding(20)
            }
            .padding(.horizontal)
            .onChange(of: context.date) { _, new in
                if new >= active.endsAt {
                    focusStore.processScheduledTriggers()
                }
            }
        }
    }

    @ViewBuilder
    private var sessionEndControls: some View {
        if supervision.hasPassword, supervision.hideEndSessionButton, !endButtonRevealedForSession {
            Button {
                showRevealPasswordSheet = true
            } label: {
                Text(l10n: "schedule_show_end")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .tint(GFTheme.forestGreen)
        } else {
            Button(role: .destructive) {
                requestEndSession()
            } label: {
                Text(l10n: "schedule_end_session")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
        }
    }

    private func requestEndSession() {
        guard supervision.hasPassword else {
            showNeedPasswordSetupAlert = true
            return
        }
        showEndPasswordSheet = true
    }
}

#Preview {
    let lists = BlocklistStore()
    return ScheduleView()
        .environmentObject(FocusSessionStore(blocklists: lists))
        .environmentObject(lists)
        .environmentObject(SupervisionStore())
        .environmentObject(RestrictionNotifyStore())
}
