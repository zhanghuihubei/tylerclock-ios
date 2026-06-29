// MARK: - ScheduledTimerView.swift
// Manage scheduled/repeating timers

import SwiftUI

struct ScheduledTimerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var timers: [ScheduledTimer] = []
    @State private var showEditSheet = false
    @State private var editingTimer: ScheduledTimer?

    var body: some View {
        NavigationStack {
            List {
                ForEach(timers) { timer in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(timer.categoryName)
                                .fontWeight(.semibold)
                            Spacer()
                            Text(formatTime(timer.scheduledTime))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        HStack(spacing: 12) {
                            Label("\(timer.durationMinutes) 分钟", systemImage: "clock")
                            if timer.isRepeating {
                                Label("每周", systemImage: "calendar")
                            }
                            if !timer.repeatDays.isEmpty {
                                Text(dayString(from: timer.repeatDays))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .font(.caption)
                    }
                    .swipeActions(edge: .trailing) {
                        Button {
                            editingTimer = timer
                            showEditSheet = true
                        } label: {
                            Label("编辑", systemImage: "pencil")
                        }
                        .tint(.blue)

                        Button(role: .destructive) {
                            DatabaseService.shared.deleteScheduledTimer(timer.id)
                            loadTimers()
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("定时计时器")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editingTimer = nil
                        showEditSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .onAppear(perform: loadTimers)
            .sheet(isPresented: $showEditSheet) {
                ScheduledTimerEditSheet(timer: editingTimer) {
                    loadTimers()
                    dismiss()
                }
            }
        }
    }

    private func loadTimers() {
        timers = DatabaseService.shared.getAllScheduledTimers()
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func dayString(from days: WeekDays) -> String {
        var result: [String] = []
        if days.contains(.monday) { result.append("一") }
        if days.contains(.tuesday) { result.append("二") }
        if days.contains(.wednesday) { result.append("三") }
        if days.contains(.thursday) { result.append("四") }
        if days.contains(.friday) { result.append("五") }
        if days.contains(.saturday) { result.append("六") }
        if days.contains(.sunday) { result.append("日") }
        return result.joined(separator: "")
    }
}

// MARK: - ScheduledTimerEditSheet

struct ScheduledTimerEditSheet: View {
    let existingTimer: ScheduledTimer?
    let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var categoryName: String = ""
    @State private var durationMinutes: Int = 25
    @State private var scheduledDate: Date = Date()
    @State private var isRepeating: Bool = false
    @State private var repeatDays: WeekDays = []

    init(timer: ScheduledTimer? = nil, onSave: @escaping () -> Void) {
        self.existingTimer = timer
        self.onSave = onSave
        if let timer = timer {
            _categoryName = State(initialValue: timer.categoryName)
            _durationMinutes = State(initialValue: timer.durationMinutes)
            _scheduledDate = State(initialValue: timer.scheduledTime)
            _isRepeating = State(initialValue: timer.isRepeating)
            _repeatDays = State(initialValue: timer.repeatDays)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("计时信息") {
                    TextField("分类名称", text: $categoryName)
                    Stepper("时长: \(durationMinutes) 分钟", value: $durationMinutes, in: 1...1440)
                }

                Section("定时") {
                    DatePicker("触发时间", selection: $scheduledDate, displayedComponents: [.date, .hourAndMinute])
                    Toggle("重复", isOn: $isRepeating)

                    if isRepeating {
                        Label("选择重复星期", systemImage: "calendar")
                        HStack(spacing: 8) {
                            ForEach(days, id: \.self) { day in
                                Button(action: {
                                    if repeatDays.contains(day) {
                                        repeatDays.remove(day)
                                    } else {
                                        repeatDays.insert(day)
                                    }
                                }) {
                                    Image(systemName: repeatDays.contains(day) ? "checkmark.circle.fill" : "circle")
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle(existingTimer != nil ? "编辑定时" : "新增定时")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveTimer() }
                        .disabled(categoryName.isEmpty)
                }
            }
        }
    }

    private var days: [WeekDays] {
        [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]
    }

    private func saveTimer() {
        if let existing = existingTimer {
            var updated = existing
            updated.categoryName = categoryName
            updated.durationMinutes = durationMinutes
            updated.scheduledTime = scheduledDate
            updated.isRepeating = isRepeating
            updated.repeatDays = repeatDays
            DatabaseService.shared.updateScheduledTimer(updated)
        } else {
            let timer = ScheduledTimer(
                categoryName: categoryName,
                durationMinutes: durationMinutes,
                scheduledTime: scheduledDate
            )
            timer.isRepeating = isRepeating
            timer.repeatDays = repeatDays
            DatabaseService.shared.insertScheduledTimer(timer)
        }
        onSave()
    }
}
