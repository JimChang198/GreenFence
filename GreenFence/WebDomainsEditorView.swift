import SwiftUI

struct WebDomainsEditorView: View {
    @Binding var domains: [String]
    @Environment(\.dismiss) private var dismiss

    @State private var newDomainRaw = ""
    @FocusState private var fieldFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                List {
                    Section {
                        HStack(spacing: 12) {
                            TextField("例如：reddit.com", text: $newDomainRaw)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($fieldFocused)
                                .foregroundStyle(GFTheme.titleText)
                                .tint(GFTheme.forestGreen)
                            Button("加入") { addDomain() }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(canAddNow ? GFTheme.forestGreen : Color.secondary.opacity(0.5))
                                .disabled(!canAddNow)
                        }
                        .listRowBackground(GFTheme.card)
                    } header: {
                        Text("新增網域")
                            .foregroundStyle(GFTheme.titleText)
                            .textCase(nil)
                    }

                    Section {
                        if domains.isEmpty {
                            Text("尚未加入網站。可輸入網域後點「加入」。")
                                .font(.subheadline)
                                .foregroundStyle(GFTheme.titleText.opacity(0.65))
                                .listRowBackground(GFTheme.card)
                        } else {
                            ForEach(domains, id: \.self) { domain in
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
                        Text("已加入（\(domains.count)）")
                            .foregroundStyle(GFTheme.titleText)
                            .textCase(nil)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("封鎖的網站")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss() }
                        .foregroundStyle(GFTheme.forestGreen)
                }
            }
            .onAppear {
                fieldFocused = true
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
        domains.remove(atOffsets: offsets)
    }
}

#Preview {
    WebDomainsEditorView(domains: .constant(["example.com", "news.ycombinator.com"]))
}
