import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var focusStore: FocusSessionStore
    @EnvironmentObject private var supervision: SupervisionStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var selectedTab = 1
    @State private var showLaunchSplash = true

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                ScheduleView()
                    .tabItem {
                        Label { Text(l10n: "tab_schedule") } icon: { Image(systemName: "calendar") }
                    }
                    .badge(focusStore.scheduleTabBadgeCount)
                    .tag(0)

                SessionsView(onManualFocusStarted: { selectedTab = 0 })
                    .tabItem {
                        Label { Text(l10n: "tab_focus_sessions") } icon: { Image(systemName: "square.stack.fill") }
                    }
                    .tag(1)

                BlocklistsView()
                    .tabItem {
                        Label { Text(l10n: "tab_blocklists") } icon: { Image(systemName: "shield.fill") }
                    }
                    .tag(2)

                PlaceholderTabView(
                    titleKey: "tab_sounds",
                    systemImage: "music.note",
                    messageKey: "placeholder_sounds_message"
                )
                .tabItem {
                    Label { Text(l10n: "tab_sounds") } icon: { Image(systemName: "music.note") }
                }
                .tag(3)

                SettingsView()
                    .tabItem {
                        Label { Text(l10n: "tab_settings") } icon: { Image(systemName: "gearshape.fill") }
                    }
                    .tag(4)
            }
            .tint(GFTheme.forestGreen)
            .onAppear {
                focusStore.processScheduledTriggers()
                RestrictionNotifySender.flushPendingIfNeeded()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    focusStore.processScheduledTriggers()
                    RestrictionNotifySender.flushPendingIfNeeded()
                }
            }
            .onReceive(Timer.publish(every: 15, on: .main, in: .common).autoconnect()) { _ in
                focusStore.processScheduledTriggers()
            }

            if showLaunchSplash {
                LaunchSplashView {
                    showLaunchSplash = false
                }
                .id("GreenFenceLaunchSplash")
                .ignoresSafeArea()
                .zIndex(10_000)
            }
        }
    }
}

#Preview {
    let lists = BlocklistStore()
    return ContentView()
        .environmentObject(lists)
        .environmentObject(FocusSessionStore(blocklists: lists))
        .environmentObject(SupervisionStore())
        .environmentObject(RestrictionNotifyStore())
}
