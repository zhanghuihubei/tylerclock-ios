// MARK: - SettingsView.swift
// Settings screen mirroring Android AppSettings

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKeys.soundEnabled) private var soundEnabled = true
    @AppStorage(SettingsKeys.vibrationEnabled) private var vibrationEnabled = true
    @AppStorage(SettingsKeys.minuteReminderInterval) private var minuteReminderInterval = 1
    @AppStorage(SettingsKeys.watchModeEnabled) private var watchModeEnabled = false
    @AppStorage(SettingsKeys.voiceControlEnabled) private var voiceEnabled = true
    @AppStorage(SettingsKeys.wakeWordEnabled) private var wakeWordEnabled = false
    @AppStorage(SettingsKeys.wakeWord) private var wakeWord = "小泰"
    @AppStorage(SettingsKeys.wakeWordTimeout) private var wakeWordTimeout = 15
    @AppStorage(SettingsKeys.startConfirmDuration) private var startConfirmDuration = 3000
    @AppStorage(SettingsKeys.completionAlertDuration) private var completionAlertDuration = 10000
    @AppStorage(SettingsKeys.completionVibration) private var completionVibration = 10000

    var body: some View {
        NavigationStack {
            Form {
                Section("计时提醒") {
                    Toggle("声音提醒", isOn: $soundEnabled)
                    Toggle("震动提醒", isOn: $vibrationEnabled)

                    Picker("每分钟提醒间隔", selection: $minuteReminderInterval) {
                        ForEach(1...60, id: \.self) { value in
                            Text("\(value) 分钟").tag(value)
                        }
                    }
                }

                Section("启动确认") {
                    Picker("长按持续时间", selection: $startConfirmDuration) {
                        ForEach([500, 1000, 1500, 2000, 2500, 3000, 3500, 4000, 5000], id: \.self) { value in
                            Text("\(value / 1000) 秒").tag(value)
                        }
                    }
                }

                Section("完成提醒") {
                    Picker("提醒时长", selection: $completionAlertDuration) {
                        ForEach([5000, 10000, 15000, 20000, 30000], id: \.self) { value in
                            Text("\(value / 1000) 秒").tag(value)
                        }
                    }
                }

                Section("手表模式") {
                    Toggle("启用手表模式", isOn: $watchModeEnabled)
                }

                Section("语音控制") {
                    Toggle("语音控制", isOn: $voiceEnabled)
                    Toggle("唤醒词检测", isOn: $wakeWordEnabled)
                        .disabled(!voiceEnabled)

                    TextField("唤醒词", text: $wakeWord)
                        .disabled(!wakeWordEnabled)

                    Picker("唤醒词超时", selection: $wakeWordTimeout) {
                        ForEach(3...30, id: \.self) { value in
                            Text("\(value) 秒").tag(value)
                        }
                    }
                    .disabled(!wakeWordEnabled)
                }

                Section("关于") {
                    Button("清除所有数据") {
                        // Reset everything
                        DatabaseService.shared.stopAllActiveSessions()
                        TimerService.shared.stopTimer()
                        SettingsService.shared.resetAll()
                    }
                    .foregroundStyle(.red)
                }
            }
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
