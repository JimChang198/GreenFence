import SwiftUI

private enum SessionSegment: String, CaseIterable {
    case now = "現在"
    case later = "稍後"
    case recurring = "重複"
}

private enum DurationMode: String, CaseIterable {
    case length = "時長"
    case endTime = "結束時間"
}

struct SessionsView: View {
    @EnvironmentObject private var blocklistStore: BlocklistStore
    @EnvironmentObject private var focusStore: FocusSessionStore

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

    private let presets: [(String, Int)] = [
        ("15 分鐘", 15),
        ("25 分鐘", 25),
        ("1 小時", 60),
        ("2 小時", 120),
        ("5 小時", 300),
        ("24 小時", 1440),
    ]

    private let weekdayPairs: [(label: String, cal: Int)] = [
        ("一", 2), ("二", 3), ("三", 4), ("四", 5), ("五", 6), ("六", 7), ("日", 1),
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                GFTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        Text("專注時段")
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
            .alert("無法建立", isPresented: $showValidationAlert) {
                Button("好", role: .cancel) {}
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
        f.locale = Locale(identifier: "zh_Hant_TW")
        f.dateFormat = "EEEE HH:mm"
        return "專注 \(f.string(from: Date()))"
    }

    private var blocklistDisplayName: String {
        guard let id = selectedBlocklistId else { return "請選擇" }
        return blocklistStore.blocklist(id: id)?.name ?? "（已刪除）"
    }

    private var segmentControl: some View {
        HStack(spacing: 0) {
            ForEach(SessionSegment.allCases, id: \.self) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { segment = item }
                } label: {
                    Text(item.rawValue)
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
                row(label: "名稱", value: sessionName, valueEditable: true)
                Divider().padding(.leading)
                rowNavigation(
                    label: "封鎖清單",
                    icon: "shield.fill",
                    value: blocklistDisplayName
                ) {
                    showBlocklistPicker = true
                }
                Divider().padding(.leading)
                rowNavigationStatic(
                    label: "裝置",
                    icon: "iphone",
                    value: "此裝置"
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
                TextField("名稱", text: $sessionName)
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
                            Text(mode.rawValue)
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
                        "結束時間",
                        selection: $endPickDate,
                        in: Date().addingTimeInterval(60)...Date().addingTimeInterval(86400 * 7),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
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
            ForEach(Array(presets.enumerated()), id: \.offset) { index, item in
                let isOn = selectedPresetIndex == index
                Button {
                    selectedPresetIndex = index
                } label: {
                    Text(item.0.uppercased())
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
                Text(selectedPresetIndex == nil ? "自訂：\(FocusSessionFormatting.durationLabel(minutes: customMinutes))" : "自訂時間")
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
                Text("開始時間")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GFTheme.titleText)
                DatePicker(
                    "",
                    selection: $scheduledStartDate,
                    in: Date().addingTimeInterval(60)...Date().addingTimeInterval(86400 * 365),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
            }
            .padding(18)
        }
        .padding(.horizontal)
    }

    private var recurringCard: some View {
        GFCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("重複日")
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
                            Text(pair.label)
                                .font(.subheadline.weight(.bold))
                                .frame(width: 40, height: 40)
                                .background(on ? GFTheme.forestGreen : GFTheme.pillBackground)
                                .foregroundStyle(on ? Color.white : GFTheme.mutedGreen)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text("開始時間")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GFTheme.titleText)
                DatePicker("", selection: $recurringTime, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
            }
            .padding(18)
        }
        .padding(.horizontal)
    }

    private var scheduledListSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("已排定")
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
        f.locale = Locale(identifier: "zh_Hant_TW")
        f.dateStyle = .medium
        f.timeStyle = .short
        let dur = FocusSessionFormatting.durationLabel(minutes: item.durationMinutes)
        return "\(f.string(from: item.fireAt)) · \(dur) · \(focusStore.blocklistName(for: item.blocklistId, store: blocklistStore))"
    }

    private var recurringListSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("重複規則")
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
        let days = rule.weekdays.sorted().map { d -> String in
            weekdayPairs.first(where: { $0.cal == d })?.label ?? "?"
        }.joined(separator: "、")
        let hm = String(format: "%02d:%02d", rule.hour, rule.minute)
        let dur = FocusSessionFormatting.durationLabel(minutes: rule.durationMinutes)
        return "週\(days) \(hm) · \(dur) · \(focusStore.blocklistName(for: rule.blocklistId, store: blocklistStore))"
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
        case .now: return "開始專注時段"
        case .later: return "加入排程"
        case .recurring: return "儲存重複規則"
        }
    }

    private func primaryAction() {
        guard let bid = selectedBlocklistId else {
            validationMessage = "請先建立並選擇一組封鎖清單。"
            showValidationAlert = true
            return
        }
        guard blocklistStore.blocklist(id: bid) != nil else {
            validationMessage = "選取的封鎖清單已不存在，請重新選擇。"
            showValidationAlert = true
            return
        }

        let name = sessionName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            validationMessage = "請輸入專注時段名稱。"
            showValidationAlert = true
            return
        }

        switch segment {
        case .now:
            guard let mins = resolvedDurationMinutes() else {
                validationMessage = "無法計算時長，請調整結束時間。"
                showValidationAlert = true
                return
            }
            let ends = Date().addingTimeInterval(TimeInterval(mins * 60))
            focusStore.startNow(name: name, blocklistId: bid, endsAt: ends)
        case .later:
            guard scheduledStartDate > Date() else {
                validationMessage = "排程開始時間必須晚於現在。"
                showValidationAlert = true
                return
            }
            guard let mins = resolvedPresetMinutes() else {
                validationMessage = "請選擇時長。"
                showValidationAlert = true
                return
            }
            focusStore.scheduleLater(name: name, blocklistId: bid, fireAt: scheduledStartDate, durationMinutes: mins)
        case .recurring:
            guard !selectedWeekdays.isEmpty else {
                validationMessage = "請至少選擇一個重複日。"
                showValidationAlert = true
                return
            }
            guard let mins = resolvedPresetMinutes() else {
                validationMessage = "請選擇時長。"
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
        if let idx = selectedPresetIndex, presets.indices.contains(idx) {
            return presets[idx].1
        }
        return max(1, customMinutes)
    }

    private var blocklistPickerSheet: some View {
        NavigationStack {
            List {
                if blocklistStore.blocklists.isEmpty {
                    Text("尚無封鎖清單，請先到「封鎖清單」分頁建立。")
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
            .navigationTitle("選擇封鎖清單")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { showBlocklistPicker = false }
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
                    Stepper("小時：\(hours)", value: $hours, in: 0...23)
                    Stepper("分鐘：\(mins)", value: $mins, in: 0...59, step: 5)
                } footer: {
                    Text("總計至少 1 分鐘，最多 24 小時。")
                }
            }
            .navigationTitle("自訂時長")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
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
