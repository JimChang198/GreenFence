import SwiftUI

@main
struct GreenFenceApp: App {
    @StateObject private var blocklistStore: BlocklistStore
    @StateObject private var focusSessionStore: FocusSessionStore

    init() {
        let lists = BlocklistStore()
        _blocklistStore = StateObject(wrappedValue: lists)
        _focusSessionStore = StateObject(wrappedValue: FocusSessionStore(blocklists: lists))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(blocklistStore)
                .environmentObject(focusSessionStore)
                // 自訂淺綠主題依亮色設計；避免系統深色模式讓 List／TextField 變白字疊在綠底上。
                .preferredColorScheme(.light)
        }
    }
}
