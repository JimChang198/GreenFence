import SwiftUI

struct WebDomainsEditorView: View {
    @Binding var domains: [String]

    @Environment(\.dismiss) private var dismiss

    @State private var newDomainRaw = ""
    @State private var showSocialDetail = false
    @State private var showNewsDetail = false
    @State private var showMetaDetail = false
    @State private var showMessagingDetail = false
    @State private var showSearchEnginesDetail = false
    @State private var topicDetailSelection: BlocklistPresetCatalog.TopicWebCategory?

    @FocusState private var fieldFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                List {
                    Section {
                        categoryToggleRow(
                            titleKey: "web_social_title",
                            subtitleKey: "web_social_subtitle",
                            inspectKey: "web_social_inspect",
                            isOn: categoryBinding(BlocklistPresetCatalog.socialCategoryDomains),
                            onInspect: { showSocialDetail = true }
                        )

                        categoryToggleRow(
                            titleKey: "web_meta_title",
                            subtitleKey: "web_meta_subtitle",
                            inspectKey: "web_meta_inspect",
                            isOn: categoryBinding(BlocklistPresetCatalog.metaCategoryDomains),
                            onInspect: { showMetaDetail = true }
                        )

                        categoryToggleRow(
                            titleKey: "web_news_title",
                            subtitleKey: "web_news_subtitle",
                            inspectKey: "web_news_inspect",
                            isOn: categoryBinding(BlocklistPresetCatalog.newsCategoryDomains),
                            onInspect: { showNewsDetail = true }
                        )

                        categoryToggleRow(
                            titleKey: "web_messaging_title",
                            subtitleKey: "web_messaging_subtitle",
                            inspectKey: "web_messaging_inspect",
                            isOn: categoryBinding(BlocklistPresetCatalog.messagingCategoryDomains),
                            onInspect: { showMessagingDetail = true }
                        )

                        categoryToggleRow(
                            titleKey: "web_search_engines_title",
                            subtitleKey: "web_search_engines_subtitle",
                            inspectKey: "web_search_engines_inspect",
                            isOn: categoryBinding(BlocklistPresetCatalog.searchEnginesCategoryDomains),
                            onInspect: { showSearchEnginesDetail = true }
                        )

                        ForEach(BlocklistPresetCatalog.topicWebCategories) { topic in
                            categoryToggleRow(
                                titleKey: topic.titleKey,
                                subtitleKey: topic.subtitleKey,
                                inspectKey: topic.inspectKey,
                                isOn: categoryBinding(topic.domains),
                                onInspect: { topicDetailSelection = topic }
                            )
                        }
                    } header: {
                        Text(l10n: "web_section_categories")
                            .foregroundStyle(GFTheme.titleText)
                            .textCase(nil)
                    } footer: {
                        Text(l10n: "web_section_categories_footer")
                            .font(.footnote)
                    }

                    Section {
                        ForEach(BlocklistPresetCatalog.filterPresets) { preset in
                            Toggle(isOn: presetBinding(preset)) {
                                Text(preset.title)
                                    .foregroundStyle(GFTheme.titleText)
                            }
                            .tint(GFTheme.forestGreen)
                        }
                    } header: {
                        Text(l10n: "web_section_presets")
                            .foregroundStyle(GFTheme.titleText)
                            .textCase(nil)
                    } footer: {
                        Text(l10n: "web_section_presets_footer")
                            .font(.footnote)
                    }

                    Section {
                        HStack(spacing: 12) {
                            TextField(L10n.t("web_domain_placeholder"), text: $newDomainRaw)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($fieldFocused)
                                .foregroundStyle(GFTheme.titleText)
                                .tint(GFTheme.forestGreen)
                            Button(L10n.t("web_add")) { addDomain() }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(canAddNow ? GFTheme.forestGreen : Color.secondary.opacity(0.5))
                                .disabled(!canAddNow)
                        }
                        .listRowBackground(GFTheme.card)
                    } header: {
                        Text(l10n: "web_manual_section")
                            .foregroundStyle(GFTheme.titleText)
                            .textCase(nil)
                    }

                    Section {
                        if domains.isEmpty {
                            Text(l10n: "web_empty_domains")
                                .font(.subheadline)
                                .foregroundStyle(GFTheme.titleText.opacity(0.65))
                                .listRowBackground(GFTheme.card)
                        } else {
                            ForEach(domains.sorted(), id: \.self) { domain in
                                HStack {
                                    Text(domain)
                                        .font(.body)
                                        .foregroundStyle(GFTheme.titleText)
                                    Spacer()
                                }
                                .listRowBackground(GFTheme.card)
                            }
                            .onDelete(perform: deleteDomains)
                        }
                    } header: {
                        Text(String(format: L10n.t("web_added_count"), domains.count))
                            .foregroundStyle(GFTheme.titleText)
                            .textCase(nil)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(L10n.t("web_nav_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common_done")) { dismiss() }
                        .foregroundStyle(GFTheme.forestGreen)
                }
            }
            .onAppear { fieldFocused = true }
            .sheet(isPresented: $showSocialDetail) {
                CategoryDetailSheet(
                    titleKey: "social_detail_title",
                    domains: BlocklistPresetCatalog.socialCategoryDomains
                )
            }
            .sheet(isPresented: $showMetaDetail) {
                CategoryDetailSheet(
                    titleKey: "category_detail_title_meta",
                    domains: BlocklistPresetCatalog.metaCategoryDomains
                )
            }
            .sheet(isPresented: $showNewsDetail) {
                CategoryDetailSheet(
                    titleKey: "category_detail_title_news",
                    domains: BlocklistPresetCatalog.newsCategoryDomains
                )
            }
            .sheet(isPresented: $showMessagingDetail) {
                CategoryDetailSheet(
                    titleKey: "category_detail_title_messaging",
                    domains: BlocklistPresetCatalog.messagingCategoryDomains
                )
            }
            .sheet(isPresented: $showSearchEnginesDetail) {
                CategoryDetailSheet(
                    titleKey: "category_detail_title_search_engines",
                    domains: BlocklistPresetCatalog.searchEnginesCategoryDomains
                )
            }
            .sheet(item: $topicDetailSelection) { topic in
                CategoryDetailSheet(
                    titleKey: topic.detailTitleKey,
                    domains: topic.domains
                )
            }
        }
    }

    private func categoryBinding(_ domainList: [String]) -> Binding<Bool> {
        Binding(
            get: {
                let set = Set(domains)
                return domainList.allSatisfy { set.contains($0) }
            },
            set: { on in
                applyDomainSet(Set(domainList), enabled: on)
            }
        )
    }

    private func categoryToggleRow(
        titleKey: String,
        subtitleKey: String,
        inspectKey: String,
        isOn: Binding<Bool>,
        onInspect: @escaping () -> Void
    ) -> some View {
        Group {
            Toggle(isOn: isOn) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(l10n: titleKey)
                        .foregroundStyle(GFTheme.titleText)
                    Text(l10n: subtitleKey)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(GFTheme.forestGreen)

            Button(action: onInspect) {
                HStack {
                    Label { Text(l10n: inspectKey) } icon: { Image(systemName: "list.bullet.rectangle") }
                        .foregroundStyle(GFTheme.forestGreen)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.secondary)
                }
            }
        }
    }

    private var canAddNow: Bool {
        normalizedNew() != nil
    }

    private func normalizedNew() -> String? {
        guard let n = WebDomainNormalizer.normalize(newDomainRaw) else { return nil }
        return n
    }

    private func addDomain() {
        guard let n = normalizedNew() else { return }
        if !domains.contains(n) {
            domains.append(n)
            domains.sort()
        }
        newDomainRaw = ""
    }

    private func deleteDomains(at offsets: IndexSet) {
        let sorted = domains.sorted()
        let toRemove = Set(offsets.map { sorted[$0] })
        domains.removeAll { toRemove.contains($0) }
    }

    private func presetBinding(_ preset: BlocklistPresetCatalog.WebFilterPreset) -> Binding<Bool> {
        Binding(
            get: {
                let set = Set(domains)
                return preset.domains.allSatisfy { set.contains($0) }
            },
            set: { on in
                applyDomainSet(Set(preset.domains), enabled: on)
            }
        )
    }

    private func applyDomainSet(_ set: Set<String>, enabled: Bool) {
        if enabled {
            for d in set where !domains.contains(d) {
                domains.append(d)
            }
            domains.sort()
        } else {
            domains.removeAll { set.contains($0) }
        }
    }
}

// MARK: - Category 類別說明（僅網域）

private struct CategoryDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let titleKey: String
    let domains: [String]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(domains, id: \.self) { host in
                        Text(host)
                            .foregroundStyle(GFTheme.titleText)
                    }
                } header: {
                    Text(String(format: L10n.t("social_detail_hosts"), domains.count))
                }
            }
            .scrollContentBackground(.hidden)
            .background(GFTheme.background)
            .navigationTitle(L10n.t(titleKey))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("common_close")) { dismiss() }
                        .foregroundStyle(GFTheme.forestGreen)
                }
            }
        }
    }
}

#Preview {
    WebDomainsEditorView(domains: .constant(["example.com"]))
}
