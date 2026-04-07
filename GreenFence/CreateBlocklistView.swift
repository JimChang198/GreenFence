import FamilyControls
import SwiftUI

struct CreateBlocklistView: View {
    /// `nil` 為新增；帶入則為編輯。
    var editingBlocklist: Blocklist?

    @EnvironmentObject private var store: BlocklistStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var webDomains: [String] = []
    @State private var blockAllWeb = false
    @State private var familySelection = FamilyActivitySelection()
    @State private var showWebEditor = false
    @State private var showAppPicker = false
    @State private var showAuthFailedAlert = false
    @State private var authFailedMessage = ""

    private var isEditing: Bool { editingBlocklist != nil }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedName.isEmpty
    }

    private var appSummary: String {
        let n = FamilySelectionHelpers.itemCount(familySelection)
        if n == 0 { return "未選擇" }
        return "已選 \(n) 項"
    }

    private var webSummary: String {
        if webDomains.isEmpty { return "未加入" }
        return "\(webDomains.count) 個網域"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        sectionHeader("清單名稱")
                        GFCard {
                            HStack {
                                Text("名稱")
                                    .font(.headline)
                                Spacer()
                                TextField("輸入名稱", text: $name)
                                    .multilineTextAlignment(.trailing)
                                    .foregroundStyle(GFTheme.mutedGreen)
                            }
                            .padding(18)
                        }

                        sectionHeader("封鎖的 App")
                        navRow(
                            title: "加入或移除 App",
                            systemImage: "plus.circle",
                            value: appSummary
                        ) {
                            Task { await openAppPicker() }
                        }

                        sectionHeader("封鎖的網站")
                        navRow(
                            title: "加入或移除網站",
                            systemImage: "plus.circle",
                            value: webSummary
                        ) {
                            showWebEditor = true
                        }

                        sectionHeader("進階")
                        GFCard {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("封鎖此裝置上所有網頁瀏覽")
                                            .font(.headline)
                                        Text("啟用後，所有瀏覽器中的上網會被封鎖；其他 App 仍可能使用網路。")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 8)
                                    Toggle("", isOn: $blockAllWeb)
                                        .labelsHidden()
                                }
                            }
                            .padding(18)
                        }

                        Button {
                            save()
                        } label: {
                            Text(isEditing ? "儲存變更" : "建立清單")
                                .font(.headline)
                                .foregroundStyle(GFTheme.titleText.opacity(0.85))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(canSave ? Color(red: 0.88, green: 0.84, blue: 0.78) : Color.gray.opacity(0.35))
                                .clipShape(Capsule())
                        }
                        .disabled(!canSave)
                        .padding(.top, 8)
                    }
                    .padding()
                }
            }
            .navigationTitle(isEditing ? "編輯封鎖清單" : "新增封鎖清單")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(GFTheme.mutedGreen)
                }
            }
            .onAppear(perform: loadEditingIfNeeded)
            .sheet(isPresented: $showWebEditor) {
                WebDomainsEditorView(domains: $webDomains)
            }
            .sheet(isPresented: $showAppPicker) {
                NavigationStack {
                    FamilyActivityPicker(selection: $familySelection)
                        .navigationTitle("選擇 App 與類別")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("完成") { showAppPicker = false }
                            }
                        }
                }
            }
            .alert("無法使用螢幕使用時間", isPresented: $showAuthFailedAlert) {
                Button("好", role: .cancel) {}
            } message: {
                Text(authFailedMessage)
            }
        }
    }

    private func loadEditingIfNeeded() {
        guard let b = editingBlocklist else { return }
        name = b.name
        webDomains = b.webDomains
        blockAllWeb = b.blockAllWebBrowsing
        if let data = b.appSelectionEncoded, let sel = FamilySelectionHelpers.decode(data) {
            familySelection = sel
        } else {
            familySelection = FamilyActivitySelection()
        }
    }

    private func openAppPicker() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            await MainActor.run { showAppPicker = true }
        } catch {
            await MainActor.run {
                authFailedMessage = error.localizedDescription
                showAuthFailedAlert = true
            }
        }
    }

    private func save() {
        let encoded = FamilySelectionHelpers.encode(familySelection)
        let count = FamilySelectionHelpers.itemCount(familySelection)

        if var existing = editingBlocklist {
            existing.name = trimmedName
            existing.webDomains = webDomains
            existing.blockAllWebBrowsing = blockAllWeb
            existing.appSelectionEncoded = encoded
            existing.appSelectionItemCount = count
            existing.modifiedAt = Date()
            store.update(existing)
        } else {
            let created = Blocklist(
                name: trimmedName,
                webDomains: webDomains,
                blockAllWebBrowsing: blockAllWeb,
                appSelectionEncoded: encoded,
                appSelectionItemCount: count
            )
            store.add(created)
        }
        dismiss()
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(GFTheme.titleText)
    }

    private func navRow(title: String, systemImage: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            GFCard {
                HStack {
                    Image(systemName: systemImage)
                        .foregroundStyle(GFTheme.forestGreen)
                    Text(title)
                        .foregroundStyle(GFTheme.titleText)
                    Spacer()
                    Text(value)
                        .font(.subheadline)
                        .foregroundStyle(GFTheme.mutedGreen)
                        .lineLimit(1)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.secondary)
                }
                .padding(18)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview("新增") {
    CreateBlocklistView(editingBlocklist: nil)
        .environmentObject(BlocklistStore())
}

#Preview("編輯") {
    CreateBlocklistView(
        editingBlocklist: Blocklist(
            name: "測試",
            webDomains: ["example.com"],
            blockAllWebBrowsing: false
        )
    )
    .environmentObject(BlocklistStore())
}
