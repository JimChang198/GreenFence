import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var focusStore: FocusSessionStore
    @EnvironmentObject private var blocklistStore: BlocklistStore

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("今天")
                            .font(.title.bold())
                            .foregroundStyle(GFTheme.forestGreen)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)

                        if let active = focusStore.activeSession {
                            activeSessionCard(active)
                        } else {
                            emptyStateCard
                        }

                        if let next = focusStore.scheduledSessions.first {
                            upcomingCard(next)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                focusStore.processScheduledTriggers()
            }
        }
    }

    private var emptyStateCard: some View {
        GFCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("尚無進行中的專注時段")
                    .font(.headline)
                    .foregroundStyle(GFTheme.titleText)
                Text("到「專注時段」分頁開始一段時間，協助你隔絕遊戲與干擾內容。")
                    .font(.subheadline)
                    .foregroundStyle(GFTheme.secondaryLabel)
            }
            .padding(20)
        }
        .padding(.horizontal)
    }

    private func activeSessionCard(_ active: ActiveFocusSession) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            GFCard {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: "timer")
                            .foregroundStyle(GFTheme.forestGreen)
                        Text("進行中")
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

                    Button(role: .destructive) {
                        focusStore.endActiveSession()
                    } label: {
                        Text("結束專注時段")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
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

    private func upcomingCard(_ item: ScheduledFocusItem) -> some View {
        GFCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("下一個排程")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GFTheme.forestGreen)
                Text(item.name)
                    .font(.headline)
                Text(upcomingSubtitle(item))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .padding(.horizontal)
    }

    private func upcomingSubtitle(_ item: ScheduledFocusItem) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_Hant_TW")
        f.dateStyle = .medium
        f.timeStyle = .short
        let dur = FocusSessionFormatting.durationLabel(minutes: item.durationMinutes)
        return "\(f.string(from: item.fireAt)) · \(dur) · \(focusStore.blocklistName(for: item.blocklistId, store: blocklistStore))"
    }
}

#Preview {
    let lists = BlocklistStore()
    return TodayView()
        .environmentObject(FocusSessionStore(blocklists: lists))
        .environmentObject(lists)
}
