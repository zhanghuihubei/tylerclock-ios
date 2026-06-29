// MARK: - SettingsService.swift
// UserDefaults-based settings, mirrors Android AppSettings

import Foundation

enum SettingsKeys {
    static let soundEnabled = "sound_enabled"
    static let vibrationEnabled = "vibration_enabled"
    static let minuteReminderInterval = "minute_reminder_interval"
    static let watchModeEnabled = "watch_mode_enabled"
    static let voiceControlEnabled = "voice_control_enabled"
    static let wakeWordEnabled = "wake_word_enabled"
    static let wakeWord = "wake_word"
    static let wakeWordTimeout = "wake_word_timeout"
    static let startConfirmDuration = "start_confirm_duration"
    static let startConfirmVibration = "start_confirm_vibration"
    static let completionAlertDuration = "completion_alert_duration"
    static let completionVibration = "completion_vibration"
}

final class SettingsService {
    static let shared = SettingsService()

    private let defaults = UserDefaults.standard

    // Sound
    var isSoundEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.soundEnabled) }
        set { defaults.set(newValue, forKey: SettingsKeys.soundEnabled) }
    }

    // Vibration
    var isVibrationEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.vibrationEnabled) }
        set { defaults.set(newValue, forKey: SettingsKeys.vibrationEnabled) }
    }

    // Minute reminder interval (1-60 minutes)
    var minuteReminderInterval: Int {
        get { defaults.integer(forKey: SettingsKeys.minuteReminderInterval) }
        set { defaults.set(max(1, min(60, newValue)), forKey: SettingsKeys.minuteReminderInterval) }
    }

    // Watch mode
    var isWatchModeEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.watchModeEnabled) }
        set { defaults.set(newValue, forKey: SettingsKeys.watchModeEnabled) }
    }

    // Voice control
    var isVoiceControlEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.voiceControlEnabled) }
        set { defaults.set(newValue, forKey: SettingsKeys.voiceControlEnabled) }
    }

    // Wake word
    var isWakeWordEnabled: Bool {
        get { defaults.bool(forKey: SettingsKeys.wakeWordEnabled) }
        set { defaults.set(newValue, forKey: SettingsKeys.wakeWordEnabled) }
    }

    var wakeWord: String {
        get { defaults.string(forKey: SettingsKeys.wakeWord) ?? "小泰" }
        set { defaults.set(newValue, forKey: SettingsKeys.wakeWord) }
    }

    var wakeWordTimeoutSeconds: Int {
        get { defaults.integer(forKey: SettingsKeys.wakeWordTimeout) }
        set { defaults.set(max(3, min(30, newValue)), forKey: SettingsKeys.wakeWordTimeout) }
    }

    // Start confirm duration (milliseconds)
    var startConfirmDuration: TimeInterval {
        get { defaults.double(forKey: SettingsKeys.startConfirmDuration) }
        set { defaults.set(max(0.5, min(10.0, newValue)), forKey: SettingsKeys.startConfirmDuration) }
    }

    var startConfirmVibration: TimeInterval {
        get { defaults.double(forKey: SettingsKeys.startConfirmVibration) }
        set { defaults.set(max(0, min(10.0, newValue)), forKey: SettingsKeys.startConfirmVibration) }
    }

    // Completion alert
    var completionAlertDuration: TimeInterval {
        get { defaults.double(forKey: SettingsKeys.completionAlertDuration) }
        set { defaults.set(max(1.0, min(30.0, newValue)), forKey: SettingsKeys.completionAlertDuration) }
    }

    var completionVibration: TimeInterval {
        get { defaults.double(forKey: SettingsKeys.completionVibration) }
        set { defaults.set(max(0, min(30.0, newValue)), forKey: SettingsKeys.completionVibration) }
    }

    func resetAll() {
        let suite = UserDefaults.standard
        for key in [
            SettingsKeys.soundEnabled, SettingsKeys.vibrationEnabled,
            SettingsKeys.minuteReminderInterval, SettingsKeys.watchModeEnabled,
            SettingsKeys.voiceControlEnabled, SettingsKeys.wakeWordEnabled,
            SettingsKeys.wakeWord, SettingsKeys.wakeWordTimeout,
            SettingsKeys.startConfirmDuration, SettingsKeys.startConfirmVibration,
            SettingsKeys.completionAlertDuration, SettingsKeys.completionVibration
        ] {
            suite.removeObject(forKey: key)
        }
    }
}
