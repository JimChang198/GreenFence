import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var supervision: SupervisionStore
    @EnvironmentObject private var restrictionNotify: RestrictionNotifyStore

    @State private var showSetPassword = false
    @State private var showChangePassword = false
    @State private var showWebhookHelp = false
    @State private var showPasswordToTurnOffHideEndButton = false

    private var webhookMissing: Bool {
        restrictionNotify.webhookURLString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var emailMissing: Bool {
        restrictionNotify.notifyEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var notificationConfigIncomplete: Bool {
        guard restrictionNotify.isEnabled else { return false }
        if emailMissing { return true }
        switch restrictionNotify.deliveryMode {
        case .webhook:
            return webhookMissing
        case .resend:
            let fromEmpty = restrictionNotify.resendFromEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            return fromEmpty || !restrictionNotify.hasResendAPIKeyStored
        }
    }

    private var configIncompleteHint: String {
        switch restrictionNotify.deliveryMode {
        case .webhook:
            return L10n.t("config_incomplete_webhook")
        case .resend:
            return L10n.t("config_incomplete_resend")
        }
    }

    private var destinationFooterText: String {
        switch restrictionNotify.deliveryMode {
        case .webhook:
            return L10n.t("dest_footer_webhook")
        case .resend:
            return L10n.t("dest_footer_resend")
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                List {
                    Section {
                        Toggle(L10n.t("notify_toggle"), isOn: $restrictionNotify.isEnabled)
                        Button {
                            showWebhookHelp = true
                        } label: {
                            Label { Text(l10n: "notify_help_link") } icon: { Image(systemName: "questionmark.circle") }
                                .foregroundStyle(GFTheme.forestGreen)
                        }
                    } header: {
                        Text(l10n: "notify_section")
                    } footer: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(l10n: "notify_footer")
                                .font(.footnote)
                            if notificationConfigIncomplete {
                                Text(configIncompleteHint)
                                    .font(.footnote)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    Section {
                        Picker(L10n.t("notify_delivery"), selection: $restrictionNotify.deliveryMode) {
                            Text("Webhook").tag(RestrictionNotifyDeliveryMode.webhook)
                            Text("Resend").tag(RestrictionNotifyDeliveryMode.resend)
                        }
                        .pickerStyle(.segmented)

                        TextField(L10n.t("notify_email_to"), text: $restrictionNotify.notifyEmail)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        if restrictionNotify.deliveryMode == .webhook {
                            TextField(L10n.t("notify_webhook_url"), text: $restrictionNotify.webhookURLString)
                                .textContentType(.URL)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        } else {
                            TextField(L10n.t("notify_resend_from"), text: $restrictionNotify.resendFromEmail)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            SecureField(L10n.t("notify_resend_key"), text: $restrictionNotify.resendAPIKeyInput)
                                .textContentType(.password)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            Button(L10n.t("notify_save_key")) {
                                restrictionNotify.saveResendAPIKeyFromInput()
                            }
                            .disabled(restrictionNotify.resendAPIKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            if restrictionNotify.hasResendAPIKeyStored {
                                Text(l10n: "notify_key_saved")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Button(L10n.t("notify_clear_key"), role: .destructive) {
                                    restrictionNotify.clearResendAPIKey()
                                }
                            }
                            Link(L10n.t("notify_resend_docs"), destination: URL(string: "https://resend.com/docs/dashboard/api-keys/introduction")!)
                                .font(.subheadline)
                        }
                    } header: {
                        Text(l10n: "notify_dest")
                    } footer: {
                        Text(destinationFooterText)
                            .font(.footnote)
                    }

                    Section {
                        if supervision.hasPassword {
                            Button(L10n.t("supervision_change")) {
                                showChangePassword = true
                            }
                            .foregroundStyle(GFTheme.forestGreen)
                        } else {
                            Button(L10n.t("supervision_set")) {
                                showSetPassword = true
                            }
                            .foregroundStyle(GFTheme.forestGreen)
                        }
                    } header: {
                        Text(l10n: "supervision_section")
                    } footer: {
                        Text(l10n: "supervision_footer")
                            .font(.footnote)
                    }

                    Section {
                        Toggle(L10n.t("hide_end_toggle"), isOn: hideEndSessionButtonBinding)
                            .disabled(!supervision.hasPassword)
                    } footer: {
                        Text(l10n: "hide_end_footer")
                            .font(.footnote)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(L10n.t("settings_title"))
        }
        .sheet(isPresented: $showSetPassword) {
            SupervisionPasswordSheet(
                title: L10n.t("set_password_title"),
                confirmFieldPlaceholder: L10n.t("set_password_confirm_ph")
            ) { pw in
                supervision.setPassword(pw)
                return true
            }
        }
        .sheet(isPresented: $showChangePassword) {
            ChangeSupervisionPasswordFlow()
                .environmentObject(supervision)
        }
        .sheet(isPresented: $showWebhookHelp) {
            WebhookSetupHelpSheet()
        }
        .sheet(isPresented: $showPasswordToTurnOffHideEndButton) {
            SupervisionPasswordSheet(title: L10n.t("password_to_disable_hide")) { pw in
                guard supervision.verifyPassword(pw) else { return false }
                supervision.hideEndSessionButton = false
                return true
            }
        }
    }

    /// 關閉「隱藏結束按鈕」須先通過密碼驗證；開啟則可直接套用。
    private var hideEndSessionButtonBinding: Binding<Bool> {
        Binding(
            get: { supervision.hideEndSessionButton },
            set: { newValue in
                if newValue {
                    supervision.hideEndSessionButton = true
                } else {
                    showPasswordToTurnOffHideEndButton = true
                }
            }
        )
    }
}

// MARK: - Webhook 教學

private struct WebhookSetupHelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Group {
                        Text(l10n: "help_q1_title")
                            .font(.headline)
                        Text(l10n: "help_q1_body")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Text(l10n: "help_q2_title")
                            .font(.headline)
                        Text(l10n: "help_q2_body")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Group {
                        Text(l10n: "help_resend_title")
                            .font(.headline)
                        numberedStep(1, L10n.t("help_resend_s1"))
                        numberedStep(2, L10n.t("help_resend_s2"))
                        numberedStep(3, L10n.t("help_resend_s3"))
                        Link(L10n.t("link_resend_docs"), destination: URL(string: "https://resend.com/docs")!)
                            .font(.subheadline.weight(.semibold))
                    }

                    Group {
                        Text(l10n: "help_zapier_title")
                            .font(.headline)
                        numberedStep(1, L10n.t("help_zapier_s1"))
                        numberedStep(2, L10n.t("help_zapier_s2"))
                        numberedStep(3, L10n.t("help_zapier_s3"))
                        numberedStep(4, L10n.t("help_zapier_s4"))
                        numberedStep(5, L10n.t("help_zapier_s5"))
                        Link(L10n.t("link_zapier"), destination: URL(string: "https://zapier.com")!)
                            .font(.subheadline.weight(.semibold))
                    }

                    Group {
                        Text(l10n: "help_make_title")
                            .font(.headline)
                        numberedStep(1, L10n.t("help_make_s1"))
                        numberedStep(2, L10n.t("help_make_s2"))
                        Link(L10n.t("link_make"), destination: URL(string: "https://www.make.com")!)
                            .font(.subheadline.weight(.semibold))
                    }

                    Group {
                        Text(l10n: "help_form_title")
                            .font(.headline)
                        Text(l10n: "help_form_body")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        HStack(spacing: 16) {
                            Link("Formspree", destination: URL(string: "https://formspree.io")!)
                            Link("Getform", destination: URL(string: "https://getform.io")!)
                        }
                        .font(.subheadline.weight(.semibold))
                    }

                    Group {
                        Text(l10n: "help_tip_title")
                            .font(.headline)
                        Text(l10n: "help_tip_body")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .background(GFTheme.background)
            .navigationTitle(L10n.t("help_nav_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("common_done")) { dismiss() }
                }
            }
        }
    }

    private func numberedStep(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n).")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GFTheme.forestGreen)
                .frame(minWidth: 22, alignment: .trailing)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(GFTheme.titleText)
        }
    }
}

// MARK: - 變更密碼（先驗證舊密碼，再輸入新密碼）

private struct ChangeSupervisionPasswordFlow: View {
    @EnvironmentObject private var supervision: SupervisionStore
    @Environment(\.dismiss) private var dismiss

    @State private var step = 0
    @State private var oldPassword = ""
    @State private var newPassword = ""
    @State private var newPasswordRepeat = ""
    @State private var showWrong = false
    @State private var showOldEmpty = false
    @State private var showMismatch = false
    @State private var showEmpty = false

    var body: some View {
        NavigationStack {
            Form {
                if step == 0 {
                    Section {
                        SecureField(L10n.t("pwd_current_label"), text: $oldPassword)
                            .textContentType(.password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } footer: {
                        if showOldEmpty {
                            Text(L10n.t("pwd_enter_current"))
                                .foregroundStyle(.red)
                        }
                        if showWrong {
                            Text(L10n.t("supervision_password_wrong"))
                                .foregroundStyle(.red)
                        }
                    }
                } else {
                    Section {
                        SecureField(L10n.t("pwd_new_label"), text: $newPassword)
                            .textContentType(.password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        SecureField(L10n.t("pwd_new_repeat"), text: $newPasswordRepeat)
                            .textContentType(.password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } footer: {
                        if showEmpty {
                            Text(L10n.t("pwd_enter_new"))
                                .foregroundStyle(.red)
                        }
                        if showMismatch {
                            Text(L10n.t("supervision_password_mismatch"))
                                .foregroundStyle(.red)
                        }
                    }
                }
            }
            .navigationTitle(step == 0 ? L10n.t("nav_verify_password") : L10n.t("nav_set_new_password"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common_cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if step == 0 {
                        Button(L10n.t("common_next")) { verifyOld() }
                            .fontWeight(.semibold)
                    } else {
                        Button(L10n.t("common_done")) { saveNew() }
                            .fontWeight(.semibold)
                    }
                }
            }
            .onChange(of: oldPassword) { _, _ in
                showWrong = false
                showOldEmpty = false
            }
            .onChange(of: newPassword) { _, _ in
                showEmpty = false
                showMismatch = false
            }
            .onChange(of: newPasswordRepeat) { _, _ in showMismatch = false }
        }
    }

    private func verifyOld() {
        let t = oldPassword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else {
            showOldEmpty = true
            showWrong = false
            return
        }
        guard supervision.verifyPassword(t) else {
            showWrong = true
            showOldEmpty = false
            return
        }
        showWrong = false
        showOldEmpty = false
        step = 1
    }

    private func saveNew() {
        showEmpty = false
        showMismatch = false
        let a = newPassword.trimmingCharacters(in: .whitespacesAndNewlines)
        let b = newPasswordRepeat.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !a.isEmpty else {
            showEmpty = true
            return
        }
        guard a == b else {
            showMismatch = true
            return
        }
        supervision.setPassword(a)
        dismiss()
    }
}

#Preview {
    SettingsView()
        .environmentObject(SupervisionStore())
        .environmentObject(RestrictionNotifyStore())
}
