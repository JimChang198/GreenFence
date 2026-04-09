import SwiftUI

private enum SessionSegment: String, CaseIterable {
    case now = "segment_now"
    case later = "segment_later"
    case recurring = "segment_recurring"
}

private enum DurationMode: String, CaseIterable {
    case length = "duration_mode_length"
    case endTime = "duration_mode_end"
}

struct SessionsView: View {
    @EnvironmentObject private var blocklistStore: BlocklistStore
    @EnvironmentObject private var focusStore: FocusSessionStore

    /// 在「現在」手動開始專注成功後呼叫（例如切換到「排程」分頁）。
    var onManualFocusStarted: () -> Void = {}

    @State private var segment: SessionSegment = .now
    @State private var sessionName = ""
    @State private var selectedBlocklistId: UUID?
    @State private var durationMode: DurationMode = .length
    @State private var selectedPresetIndex: Int? = 3
    @State private var customMinutes: Int = 120
    @State private var endPickDate: Date = Calendar.current.date(byAdding: .hour, value: 2, to: Date()) ?? Date()

    @State private var scheduledStartDate: Date = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
    @State private var selectedWeekdays: Set<Int> = [2, 3, 4, 5, 6]
    @State private var recurringTime: Date = {
        var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        c.hour = 9
        c.minute = 0
        return Calendar.current.date(from: c) ?? Date()
    }()

    @State private var showBlocklistPicker = false
    @State private var showCustomDuration = false
    @State private var showValidationAlert = false
    @State private var validationMessage = ""

    private let presetDefs: [(key: String, minutes: Int)] = [
        ("preset_15m", 15),
        ("preset_25m", 25),
        ("preset_1h", 60),
        ("preset_2h", 120),
        ("preset_5h", 300),
        ("preset_24h", 1440),
    ]

    private let weekdayPairs: [(key: String, cal: Int)] = [
        ("wd_mon", 2), ("wd_tue", 3), ("wd_wed", 4), ("wd_thu", 5), ("wd_fri", 6), ("wd_sat", 7), ("wd_sun", 1),
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        Text(l10n: "sessions_title")
                            .font(.title2.bold())
                            .foregroundStyle(GFTheme.forestGreen)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 4)

                        segmentControl

                        sessionCard

                        if segment == .now {
                            durationCard
                        } else {
                            durationPresetsOnly
                        }

                        if segment == .later {
                            laterScheduleCard
                        }

                        if segment == .recurring {
                            recurringCard
                        }

                        if segment == .later, !focusStore.scheduledSessions.isEmpty {
                            scheduledListSection
                        }

                        if segment == .recurring, !focusStore.recurringRules.isEmpty {
                            recurringListSection
                        }

                        primaryButton
                    }
                    .padding(.bottom, 24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                bootstrapDefaults()
                focusStore.processScheduledTriggers()
            }
            .sheet(isPresented: $showBlocklistPicker) {
                blocklistPickerSheet
            }
            .sheet(isPresented: $showCustomDuration) {
                CustomDurationSheet(minutes: $customMinutes) {
                    selectedPresetIndex = nil
                    showCustomDuration = false
                }
            }
            .alert(L10n.t("sessions_cannot_create"), isPresented: $showValidationAlert) {
                Button(L10n.t("common_ok"), role: .cancel) {}
            } message: {
                Text(validationMessage)
            }
        }
    }

    private func bootstrapDefaults() {
        if sessionName.isEmpty {
            sessionName = defaultSessionTitle()
        }
        if selectedBlocklistId == nil, let first = blocklistStore.blocklists.first {
            selectedBlocklistId = first.id
        }
    }

    private func defaultSessionTitle() -> String {
        let f = DateFormatter()
        f.locale = .current
        f.dateFormat = "EEEE HH:mm"
        return String(format: L10n.t("session_default_title"), f.string(from: Date()))
    }

    private var blocklistDisplayName: String {
        guard let id = selectedBlocklistId else { return L10n.t("sessions_choose_blocklist") }
        return blocklistStore.blocklist(id: id)?.name ?? L10n.t("blocklist_deleted")
    }

    private var segmentControl: some View {
        HStack(spacing: 0) {
            ForEach(SessionSegment.allCases, id: \.self) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { segment = item }
                } label: {
                    Text(l10n: item.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(segment == item ? Color.white : GFTheme.forestGreen.opacity(0.55))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(segment == item ? GFTheme.forestGreen : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(GFTheme.pillBackground)
        .clipShape(Capsule())
        .padding(.horizontal)
    }

    private var sessionCard: some View {
        GFCard {
            VStack(spacing: 0) {
                row(label: L10n.t("sessions_name"), value: sessionName, valueEditable: true)
                Divider().padding(.leading)
                rowNavigation(
                    label: L10n.t("sessions_blocklist"),
                    icon: "shield.fill",
                    value: blocklistDisplayName
                ) {
                    showBlocklistPicker = true
                }
                Divider().padding(.leading)
                rowNavigationStatic(
                    label: L10n.t("sessions_device"),
                    icon: "iphone",
                    value: L10n.t("sessions_this_device")
                )
            }
        }
        .padding(.horizontal)
    }

    private func row(label: String, value: String, valueEditable: Bool) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(GFTheme.titleText)
            Spacer()
            if valueEditable {
                TextField(L10n.t("sessions_name"), text: $sessionName)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(GFTheme.mutedGreen)
            } else {
                Text(value)
                    .foregroundStyle(GFTheme.mutedGreen)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private func rowNavigation(label: String, icon: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(GFTheme.forestGreen)
                    .frame(width: 28, alignment: .leading)
                Text(label)
                    .foregroundStyle(GFTheme.titleText)
                Spacer()
                Text(value)
                    .foregroundStyle(GFTheme.mutedGreen)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.secondary.opacity(0.8))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }

    private func rowNavigationStatic(label: String, icon: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(GFTheme.forestGreen)
                .frame(width: 28, alignment: .leading)
            Text(label)
                .foregroundStyle(GFTheme.titleText)
            Spacer()
            Text(value)
                .foregroundStyle(GFTheme.mutedGreen)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.secondary.opacity(0.2))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private var durationCard: some View {
        GFCard {
            VStack(spacing: 16) {
                HStack(spacing: 0) {
                    ForEach(DurationMode.allCases, id: \.self) { mode in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) { durationMode = mode }
                        } label: {
                            Text(l10n: mode.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(durationMode == mode ? Color.white : GFTheme.forestGreen.opacity(0.55))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    Capsule()
                                        .fill(durationMode == mode ? GFTheme.forestGreen : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(GFTheme.pillBackground)
                .clipShape(Capsule())

                if durationMode == .length {
                    presetGrid
                    customDurationButton
                } else {
                    DatePicker(
                        L10n.t("sessions_end_time"),
                        selection: $endPickDate,
                        in: Date().addingTimeInterval(60)...Date().addingTimeInterval(86400 * 7),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .environment(\.locale, .current)
                }
            }
            .padding(18)
        }
        .padding(.horizontal)
    }

    private var durationPresetsOnly: some View {
        GFCard {
            VStack(spacing: 16) {
                presetGrid
                customDurationButton
            }
            .padding(18)
        }
        .padding(.horizontal)
    }

    private var presetGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(Array(presetDefs.enumerated()), id: \.offset) { index, item in
                let isOn = selectedPresetIndex == index
                Button {
                    selectedPresetIndex = index
                } label: {
                    Text(l10n: item.key)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isOn ? Color.white : GFTheme.mutedGreen)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .fill(isOn ? GFTheme.forestGreen : GFTheme.pillBackground)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var customDurationButton: some View {
        Button {
            showCustomDuration = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "pencil")
                Text(
                    selectedPresetIndex == nil
                        ? String(format: L10n.t("sessions_custom_duration"), FocusSessionFormatting.durationLabel(minutes: customMinutes))
                        : L10n.t("sessions_custom_time")
                )
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(GFTheme.forestGreen)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(GFTheme.pillBackground)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var laterScheduleCard: some View {
        GFCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(l10n: "sessions_start_time")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GFTheme.titleText)
                DatePicker(
                    "",
                    selection: $scheduledStartDate,
                    in: Date().addingTimeInterval(60)...Date().addingTimeInterval(86400 * 365),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .environment(\.locale, .current)
            }
            .padding(18)
        }
        .padding(.horizontal)
    }

    private var recurringCard: some View {
        GFCard {
            VStack(alignment: .leading, spacing: 16) {
                Text(l10n: "sessions_repeat_days")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GFTheme.titleText)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 40), spacing: 8)], spacing: 8) {
                    ForEach(weekdayPairs, id: \.cal) { pair in
                        let on = selectedWeekdays.contains(pair.cal)
                        Button {
                            if on {
                                selectedWeekdays.remove(pair.cal)
                            } else {
                                selectedWeekdays.insert(pair.cal)
                            }
                        } label: {
                            Text(l10n: pair.key)
                                .font(.subheadline.weight(.bold))
                                .frame(width: 40, height: 40)
                                .background(on ? GFTheme.forestGreen : GFTheme.pillBackground)
                                .foregroundStyle(on ? Color.white : GFTheme.mutedGreen)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text(l10n: "sessions_start_time")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GFTheme.titleText)
                DatePicker("", selection: $recurringTime, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .environment(\.locale, .current)
            }
            .padding(18)
        }
        .padding(.horizontal)
    }

    private var scheduledListSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(l10n: "sessions_scheduled")
                .font(.headline)
                .foregroundStyle(GFTheme.titleText)
                .padding(.horizontal)
            ForEach(focusStore.scheduledSessions) { item in
                GFCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name)
                                .font(.headline)
                            Text(scheduledSubtitle(item))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            focusStore.deleteScheduled(id: item.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                    .padding(16)
                }
                .padding(.horizontal)
            }
        }
    }

    private func scheduledSubtitle(_ item: ScheduledFocusItem) -> String {
        let f = DateFormatter()
        f.locale = .current
        f.dateStyle = .medium
        f.timeStyle = .short
        let dur = FocusSessionFormatting.durationLabel(minutes: item.durationMinutes)
        return "\(f.string(from: item.fireAt)) · \(dur) · \(focusStore.blocklistName(for: item.blocklistId, store: blocklistStore))"
    }

    private var recurringListSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(l10n: "sessions_recurring_rules")
                .font(.headline)
                .foregroundStyle(GFTheme.titleText)
                .padding(.horizontal)
            ForEach(focusStore.recurringRules) { rule in
                GFCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(rule.name)
                                .font(.headline)
                            Text(recurringSubtitle(rule))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: .init(
                            get: { rule.isEnabled },
                            set: { _ in focusStore.toggleRecurring(id: rule.id) }
                        ))
                        .labelsHidden()
                        Button(role: .destructive) {
                            focusStore.deleteRecurring(id: rule.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                    .padding(16)
                }
                .padding(.horizontal)
            }
        }
    }

    private func recurringSubtitle(_ rule: RecurringFocusRule) -> String {
        let days = rule.weekdays.sorted().map { weekdayLabel(cal: $0) }.joined(separator: L10n.t("weekday_list_sep"))
        let hm = String(format: "%02d:%02d", rule.hour, rule.minute)
        let dur = FocusSessionFormatting.durationLabel(minutes: rule.durationMinutes)
        return String(
            format: L10n.t("sessions_recurring_line"),
            days,
            hm,
            dur,
            focusStore.blocklistName(for: rule.blocklistId, store: blocklistStore)
        )
    }

    private func weekdayLabel(cal: Int) -> String {
        weekdayPairs.first(where: { $0.cal == cal }).map { L10n.t($0.key) } ?? "?"
    }

    private var primaryButton: some View {
        Button(action: primaryAction) {
            Text(primaryButtonTitle)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(GFTheme.sageGreen)
                .clipShape(Capsule())
        }
        .padding(.horizontal)
        .padding(.top, 4)
    }

    private var primaryButtonTitle: String {
        switch segment {
        case .now: return L10n.t("sessions_primary_now")
        case .later: return L10n.t("sessions_primary_later")
        case .recurring: return L10n.t("sessions_primary_recurring")
        }
    }

    private func primaryAction() {
        guard let bid = selectedBlocklistId else {
            validationMessage = L10n.t("sessions_validation_no_list")
            showValidationAlert = true
            return
        }
        guard blocklistStore.blocklist(id: bid) != nil else {
            validationMessage = L10n.t("sessions_validation_list_gone")
            showValidationAlert = true
            return
        }

        let name = sessionName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            validationMessage = L10n.t("sessions_validation_no_name")
            showValidationAlert = true
            return
        }

        switch segment {
        case .now:
            guard let mins = resolvedDurationMinutes() else {
                validationMessage = L10n.t("sessions_validation_duration")
                showValidationAlert = true
                return
            }
            let ends = Date().addingTimeInterval(TimeInterval(mins * 60))
            focusStore.startNow(name: name, blocklistId: bid, endsAt: ends)
            onManualFocusStarted()
        case .later:
            guard scheduledStartDate > Date() else {
                validationMessage = L10n.t("sessions_validation_schedule_past")
                showValidationAlert = true
                return
            }
            guard let mins = resolvedPresetMinutes() else {
                validationMessage = L10n.t("sessions_validation_pick_duration")
                showValidationAlert = true
                return
            }
            focusStore.scheduleLater(name: name, blocklistId: bid, fireAt: scheduledStartDate, durationMinutes: mins)
        case .recurring:
            guard !selectedWeekdays.isEmpty else {
                validationMessage = L10n.t("sessions_validation_weekdays")
                showValidationAlert = true
                return
            }
            guard let mins = resolvedPresetMinutes() else {
                validationMessage = L10n.t("sessions_validation_pick_duration")
                showValidationAlert = true
                return
            }
            let cal = Calendar.current
            let t = cal.dateComponents([.hour, .minute], from: recurringTime)
            let h = t.hour ?? 9
            let m = t.minute ?? 0
            let rule = RecurringFocusRule(
                id: UUID(),
                name: name,
                blocklistId: bid,
                weekdays: Array(selectedWeekdays).sorted(),
                hour: h,
                minute: m,
                durationMinutes: mins,
                isEnabled: true
            )
            focusStore.addRecurringRule(rule)
        }
    }

    private func resolvedDurationMinutes() -> Int? {
        if durationMode == .length {
            return resolvedPresetMinutes()
        }
        let secs = endPickDate.timeIntervalSince(Date())
        let mins = Int(ceil(secs / 60.0))
        return max(1, mins)
    }

    private func resolvedPresetMinutes() -> Int? {
        if let idx = selectedPresetIndex, presetDefs.indices.contains(idx) {
            return presetDefs[idx].minutes
        }
        return max(1, customMinutes)
    }

    private var blocklistPickerSheet: some View {
        NavigationStack {
            List {
                if blocklistStore.blocklists.isEmpty {
                    Text(l10n: "sessions_no_blocklists_hint")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(blocklistStore.blocklists) { list in
                        Button {
                            selectedBlocklistId = list.id
                            showBlocklistPicker = false
                        } label: {
                            HStack {
                                Text(list.name)
                                Spacer()
                                if selectedBlocklistId == list.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(GFTheme.forestGreen)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.t("sessions_pick_blocklist"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common_close")) { showBlocklistPicker = false }
                }
            }
        }
    }
}

// MARK: - 自訂分鐘數

private struct CustomDurationSheet: View {
    @Binding var minutes: Int
    var onDone: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var hours: Int = 1
    @State private var mins: Int = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(String(format: L10n.t("custom_duration_hours"), hours), value: $hours, in: 0...23)
                    Stepper(String(format: L10n.t("custom_duration_mins"), mins), value: $mins, in: 0...59, step: 5)
                } footer: {
                    Text(l10n: "custom_duration_footer")
                }
            }
            .navigationTitle(L10n.t("custom_duration_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.t("common_cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("common_done")) {
                        let total = min(24 * 60, max(1, hours * 60 + mins))
                        minutes = total
                        onDone()
                        dismiss()
                    }
                }
            }
            .onAppear {
                hours = minutes / 60
                mins = minutes % 60
            }
        }
    }
}

#Preview {
    let lists = BlocklistStore()
    return SessionsView()
        .environmentObject(lists)
        .environmentObject(FocusSessionStore(blocklists: lists))
}
