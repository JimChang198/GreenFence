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
        if n == 0 { return L10n.t("create_none_selected") }
        return String(format: L10n.t("create_selected_count"), n)
    }

    private var webSummary: String {
        if webDomains.isEmpty { return L10n.t("create_sites_none") }
        return String(format: L10n.t("create_sites_count"), webDomains.count)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        sectionHeader(L10n.t("create_list_name_section"))
                        GFCard {
                            HStack {
                                Text(l10n: "create_list_name_label")
                                    .font(.headline)
                                Spacer()
                                TextField(L10n.t("create_list_name_placeholder"), text: $name)
                                    .multilineTextAlignment(.trailing)
                                    .foregroundStyle(GFTheme.mutedGreen)
                            }
                            .padding(18)
                        }

                        sectionHeader(L10n.t("create_block_apps"))
                        navRow(
                            title: L10n.t("create_add_remove_apps"),
                            systemImage: "plus.circle",
                            value: appSummary
                        ) {
                            Task { await openAppPicker() }
                        }

                        sectionHeader(L10n.t("create_block_sites"))
                        navRow(
                            title: L10n.t("create_add_remove_sites"),
                            systemImage: "plus.circle",
                            value: webSummary
                        ) {
                            showWebEditor = true
                        }

                        sectionHeader(L10n.t("create_advanced"))
                        GFCard {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(l10n: "create_block_all_browsers_title")
                                            .font(.headline)
                                        Text(l10n: "create_block_all_browsers_footer")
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
                            Text(l10n: isEditing ? "create_save_changes" : "create_new_list")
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
            .navigationTitle(L10n.t(isEditing ? "create_edit_title" : "create_new_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common_cancel")) { dismiss() }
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
                        .navigationTitle(L10n.t("family_picker_title"))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(L10n.t("common_done")) { showAppPicker = false }
                            }
                        }
                }
            }
            .alert(L10n.t("screen_time_unavailable"), isPresented: $showAuthFailedAlert) {
                Button(L10n.t("common_ok"), role: .cancel) {}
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
            existing.socialCategoryOverlayEncoded = nil
            existing.categoryOverlays = nil
            existing.appSelectionItemCount = count
            existing.modifiedAt = Date()
            store.update(existing)
        } else {
            let created = Blocklist(
                name: trimmedName,
                webDomains: webDomains,
                blockAllWebBrowsing: blockAllWeb,
                appSelectionEncoded: encoded,
                socialCategoryOverlayEncoded: nil,
                categoryOverlays: nil,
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
