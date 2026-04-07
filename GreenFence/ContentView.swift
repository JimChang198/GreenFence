import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var focusStore: FocusSessionStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var selectedTab = 1
    @State private var showLaunchSplash = true

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                TodayView()
                    .tabItem {
                        Label("今日", systemImage: "sun.max.fill")
                    }
                    .tag(0)

                SessionsView()
                    .tabItem {
                        Label("專注時段", systemImage: "square.stack.fill")
                    }
                    .tag(1)

                BlocklistsView()
                    .tabItem {
                        Label("封鎖清單", systemImage: "shield.fill")
                    }
                    .tag(2)

                PlaceholderTabView(
                    title: "聲音",
                    systemImage: "music.note",
                    message: "可在此加入專注背景音（後續版本）。"
                )
                .tabItem {
                    Label("聲音", systemImage: "music.note")
                }
                .tag(3)

                PlaceholderTabView(
                    title: "設定",
                    systemImage: "gearshape.fill",
                    message: "通知、帳號與關於本 App。"
                )
                .tabItem {
                    Label("設定", systemImage: "gearshape.fill")
                }
                .tag(4)
            }
            .tint(GFTheme.forestGreen)
            .onAppear {
                focusStore.processScheduledTriggers()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    focusStore.processScheduledTriggers()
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
}
