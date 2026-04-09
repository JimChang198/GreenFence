import SwiftUI

/// 輸入監管密碼的共用表單。`onSubmit` 回傳 `true` 時會關閉；驗證模式回傳 `false` 時顯示「密碼不正確」。
struct SupervisionPasswordSheet: View {
    let title: String
    /// 非空時顯示第二個欄位（設定／變更密碼時須與第一次相同）。
    let confirmFieldPlaceholder: String
    let onSubmit: (String) -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var confirmRepeat = ""
    @State private var showMismatch = false
    @State private var showWrong = false
    @State private var showEmpty = false

    init(title: String, confirmFieldPlaceholder: String = "", onSubmit: @escaping (String) -> Bool) {
        self.title = title
        self.confirmFieldPlaceholder = confirmFieldPlaceholder
        self.onSubmit = onSubmit
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(L10n.t("supervision_password_label"), text: $password)
                        .textContentType(.password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if !confirmFieldPlaceholder.isEmpty {
                        SecureField(confirmFieldPlaceholder, text: $confirmRepeat)
                            .textContentType(.password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                } footer: {
                    if showEmpty {
                        Text(L10n.t("supervision_password_empty"))
                            .foregroundStyle(.red)
                    }
                    if showMismatch {
                        Text(L10n.t("supervision_password_mismatch"))
                            .foregroundStyle(.red)
                    }
                    if showWrong {
                        Text(L10n.t("supervision_password_wrong"))
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common_cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("common_confirm")) { attemptSubmit() }
                        .fontWeight(.semibold)
                }
            }
            .onChange(of: password) { _, _ in
                showWrong = false
                showEmpty = false
            }
            .onChange(of: confirmRepeat) { _, _ in
                showMismatch = false
            }
        }
    }

    private func attemptSubmit() {
        showWrong = false
        showEmpty = false
        showMismatch = false

        let trimmed = password.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedConfirm = confirmRepeat.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            showEmpty = true
            return
        }

        if !confirmFieldPlaceholder.isEmpty {
            guard trimmed == trimmedConfirm else {
                showMismatch = true
                return
            }
        }

        guard onSubmit(trimmed) else {
            if confirmFieldPlaceholder.isEmpty {
                showWrong = true
            }
            return
        }
        dismiss()
    }
}
