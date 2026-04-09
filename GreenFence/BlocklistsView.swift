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
                            Label { Text(l10n: "blocklists_add") } icon: { Image(systemName: "plus.circle.fill") }
                                .foregroundStyle(GFTheme.forestGreen)
                        }
                    }

                    Section {
                        if store.blocklists.isEmpty {
                            Text(l10n: "blocklists_empty")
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
                        Text(l10n: "blocklists_my_lists")
                    }

                    Section {
                        Button {
                            showScreenTimeInfo = true
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(l10n: "blocklists_about_blocking")
                                    .font(.headline)
                                Text(l10n: "blocklists_about_blocking_body")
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
            .navigationTitle(L10n.t("blocklists_title"))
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
                    Text(l10n: "screen_time_info_intro")
                        .font(.headline)
                    bullet(L10n.t("bullet_dev_family_controls"))
                    bullet(L10n.t("bullet_app_deviceactivity"))
                    bullet(L10n.t("bullet_user_authorize"))
                    Text(l10n: "screen_time_info_footer")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .background(GFTheme.background)
            .navigationTitle(L10n.t("screen_time_info_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("common_done")) { dismiss() }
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
