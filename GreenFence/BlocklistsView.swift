import SwiftUI

struct BlocklistsView: View {
    @EnvironmentObject private var store: BlocklistStore
    @State private var showCreate = false
    @State private var blocklistToEdit: Blocklist?
    @State private var showScreenTimeInfo = false

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                List {
                    Section {
                        Button {
                            showCreate = true
                        } label: {
                            Label("新增封鎖清單", systemImage: "plus.circle.fill")
                                .foregroundStyle(GFTheme.forestGreen)
                        }
                    }

                    Section {
                        if store.blocklists.isEmpty {
                            Text("尚無清單。點上方「新增封鎖清單」建立第一組規則。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .listRowBackground(Color.clear)
                        } else {
                            ForEach(store.blocklists) { item in
                                Button {
                                    blocklistToEdit = item
                                } label: {
                                    blocklistRow(item)
                                }
                                .buttonStyle(.plain)
                            }
                            .onDelete(perform: delete)
                        }
                    } header: {
                        Text("我的清單")
                    }

                    Section {
                        Button {
                            showScreenTimeInfo = true
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("關於系統級封鎖")
                                    .font(.headline)
                                Text("在 iOS 上封鎖 App 與網站需使用「螢幕使用時間」相關 API（Family Controls、Managed Settings）。請在 Xcode 為主 App 與擴充功能加入對應 Capability，並向 Apple 申請核准。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("封鎖清單")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showCreate) {
                CreateBlocklistView(editingBlocklist: nil)
                    .environmentObject(store)
            }
            .sheet(item: $blocklistToEdit) { list in
                CreateBlocklistView(editingBlocklist: list)
                    .environmentObject(store)
            }
            .sheet(isPresented: $showScreenTimeInfo) {
                ScreenTimeInfoSheet()
            }
        }
    }

    private func blocklistRow(_ item: Blocklist) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.name)
                .font(.headline)
                .foregroundStyle(GFTheme.titleText)
            Text(item.summarySubtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func delete(at offsets: IndexSet) {
        let lists = store.blocklists
        for index in offsets {
            store.delete(id: lists[index].id)
        }
    }
}

private struct ScreenTimeInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("實作封鎖功能時，你需要：")
                        .font(.headline)
                    bullet("在 Apple Developer 申請 Family Controls (Screen Time) 權限。")
                    bullet("主 App 使用 FamilyControls、DeviceActivity；擴充使用 ManagedSettings 套用封鎖。")
                    bullet("使用者須在系統設定中授權你的 App 管理螢幕使用時間。")
                    Text("此專案目前提供與 Freedom 類似的介面與流程骨架；請在取得權限後把選取的 ApplicationToken、WebDomain 寫入 ManagedSettingsStore。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .background(GFTheme.background)
            .navigationTitle("系統封鎖說明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
            Text(text)
                .font(.subheadline)
        }
    }
}

#Preview {
    BlocklistsView()
        .environmentObject(BlocklistStore())
}
