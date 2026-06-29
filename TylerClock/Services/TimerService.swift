// MARK: - TimerService.swift
// Core background timer service — replaces Android's TimerService

import Foundation
import Combine

@MainActor
final class TimerService: ObservableObject {
    static let shared = TimerService()

    @Published var activeSession: TimerSession?
    @Published var isRunning = false
    @Published var isPaused = false

    private var timer: DispatchSourceTimer?
    private var sessionQueue: DispatchQueue

    private init() {
        sessionQueue = DispatchQueue(label: "com.tylerclock.timerService")
    }

    deinit {
        timer?.cancel()
    }

    // MARK: - Start

    func startTimer(category: Category) {
        // Stop any existing session first
        stopAllSessions()

        var session = TimerSession(
            categoryId: category.id,
            categoryName: category.name,
            totalDurationMinutes: category.durationMinutes
        )
        session.resume()

        let sessionId = DatabaseService.shared.insertTimerSession(session)
        session.id = sessionId
        activeSession = session
        isRunning = true
        isPaused = false

        // Persist initial state
        DatabaseService.shared.updateTimerSession(session)

        // Start tick timer
        startTickTimer()

        // Notify TTS
        TTSService.shared.speak("\(category.name)计时开始")

        // Schedule completion notification
        scheduleCompletionNotification(for: session)

        // Broadcast update
        NotificationCenter.default.post(name: .timerUpdated, object: nil)
        broadcastToWidget(session)
    }

    // MARK: - Pause / Resume

    func pauseOrResume() {
        guard var session = activeSession else { return }

        if session.isPaused {
            session.resume()
            isPaused = false
            startTickTimer()
            scheduleCompletionNotification(for: session)
            scheduleNextMinuteReminder(for: session)
        } else {
            session.pause()
            isPaused = true
            stopTickTimer()
            cancelAllNotifications()
        }

        DatabaseService.shared.updateTimerSession(session)
        activeSession = session

        NotificationCenter.default.post(name: .timerUpdated, object: nil)
        broadcastToWidget(session)
    }

    // MARK: - Stop

    func stopTimer() {
        stopTickTimer()
        cancelAllNotifications()
        stopAllSessions()
        activeSession = nil
        isRunning = false
        isPaused = false

        NotificationCenter.default.post(name: .timerUpdated, object: nil)
        broadcastToWidget(nil)
    }

    // MARK: - Tick Timer (1-second precision)

    private func startTickTimer() {
        stopTickTimer()

        timer = DispatchSource.makeTimerSource(queue: sessionQueue)
        timer?.schedule(deadline: .now(), repeating: .seconds(1), leeway: .milliseconds(100))
        timer?.setEventHandler { [weak self] in
            self?.tick()
        }
        timer?.resume()
    }

    private func stopTickTimer() {
        timer?.cancel()
        timer = nil
    }

    private func tick() {
        guard var session = activeSession, session.isRunning && !session.isPaused else {
            stopTickTimer()
            return
        }

        // Update computed elapsed seconds
        let computedElapsed = session.computedElapsedSeconds
        session.elapsedSeconds = computedElapsed

        // Update DB
        DatabaseService.shared.updateTimerSession(session)
        activeSession = session
        broadcastToWidget(session)

        // Check completion
        if session.isCompleted {
            handleCompletion(session: session)
            return
        }

        // Minute reminder
        let currentMinute = computedElapsed / 60
        let interval = SettingsService.shared.minuteReminderInterval
        if currentMinute > 0 && currentMinute % interval == 0 {
            handleMinuteReminder(currentMinute: currentMinute)
        }

        // Broadcast update
        NotificationCenter.default.post(name: .timerUpdated, object: nil)
    }

    // MARK: - Completion

    private func handleCompletion(session: TimerSession) {
        stopTickTimer()
        session.stop()
        DatabaseService.shared.updateTimerSession(session)
        activeSession = session
        isRunning = false

        // Notify
        NotificationService.shared.showCompletionNotification(
            categoryName: session.categoryName,
            durationMinutes: session.totalDurationMinutes
        )
        TTSService.shared.speak("\(session.categoryName)计时完成")
        if SettingsService.shared.isVibrationEnabled {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
        playBeepSound()

        NotificationCenter.default.post(name: .timerCompleted, object: nil)
    }

    // MARK: - Minute Reminder

    private let reminderQueue = DispatchQueue(label: "com.tylerclock.reminder")
    private var _lastNotifiedMinute = 0

    private var lastNotifiedMinute: Int {
        reminderQueue.sync { _lastNotifiedMinute }
    }

    private func setLastNotifiedMinute(_ value: Int) {
        reminderQueue.async { self._lastNotifiedMinute = value }
    }

    private func handleMinuteReminder(currentMinute: Int) {
        guard currentMinute != lastNotifiedMinute else { return }
        setLastNotifiedMinute(currentMinute)

        if let session = activeSession {
            TTSService.shared.speak(
                "已运行\(session.elapsedMinutes)分钟，剩余\(session.remainingMinutes)分钟"
            )
        }
        if SettingsService.shared.isVibrationEnabled {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    // MARK: - Notification Scheduling

    private func scheduleCompletionNotification(for session: TimerSession) {
        let fireDate = session.startTime.addingTimeInterval(TimeInterval(session.totalDurationMinutes * 60))
        NotificationService.shared.scheduleNotification(
            title: "计时完成提醒",
            body: "\(session.categoryName) 将在 \(session.totalDurationMinutes) 分钟后完成",
            fireDate: fireDate,
            identifier: "completion_\(session.id)"
        )
    }

    private func scheduleNextMinuteReminder(for session: TimerSession) {
        let interval = SettingsService.shared.minuteReminderInterval
        let nextFire = session.startTime.addingTimeInterval(TimeInterval((lastNotifiedMinute + interval) * 60))
        NotificationService.shared.scheduleNotification(
            title: "计时提醒",
            body: "已运行 \(lastNotifiedMinute) 分钟",
            fireDate: nextFire,
            identifier: "minute_\(session.id)_\(lastNotifiedMinute + interval)"
        )
    }

    private func cancelAllNotifications() {
        NotificationService.shared.cancelAll()
    }

    // MARK: - Helpers

    private func stopAllSessions() {
        DatabaseService.shared.stopAllActiveSessions()
    }

    private func playBeepSound() {
        // Simple beep using AudioServicesPlaySystemSound
        AudioServicesPlaySystemSound(1000) // Alert sound
    }

    // Restore session from DB (e.g., after app relaunch)
    func restoreSession() {
        guard var session = DatabaseService.shared.getActiveTimerSession() else {
            activeSession = nil
            return
        }

        // Check if still running
        if !session.isRunning || session.isCompleted {
            // Complete it or stop it
            if session.isCompleted && session.isRunning {
                session.stop()
                DatabaseService.shared.updateTimerSession(session)
                NotificationService.shared.showCompletionNotification(
                    categoryName: session.categoryName,
                    durationMinutes: session.totalDurationMinutes
                )
            }
            activeSession = nil
            return
        }

        // Recompute elapsed time from stored start time
        if session.isRunning && !session.isPaused {
            let expectedElapsed = Int(Date().timeIntervalSince(session.startTime) / 60) * 60
            session.elapsedSeconds = min(session.computedElapsedSeconds, expectedElapsed + 1)
            session.lastResumeDate = Date()
        }

        DatabaseService.shared.updateTimerSession(session)
        activeSession = session
        isRunning = true
        isPaused = session.isPaused

        if !isPaused {
            startTickTimer()
            scheduleCompletionNotification(for: session)
        }
    }

    // MARK: - Widget Broadcast

    private func broadcastToWidget(_ session: TimerSession?) {
        let defaults = UserDefaults(suiteName: "group.tylerclock.widget")
        guard let session = session else {
            defaults?.removeObject(forKey: "activeSession")
            return
        }
        let dto = TimerSessionDTO(
            categoryName: session.categoryName,
            totalDurationMinutes: session.totalDurationMinutes,
            savedElapsedSeconds: session.elapsedSeconds,
            isRunning: session.isRunning,
            isPaused: session.isPaused,
            startTime: session.startTime.timeIntervalSince1970,
            lastResumeDate: session.lastResumeDate?.timeIntervalSince1970 ?? session.startTime.timeIntervalSince1970
        )
        if let data = try? JSONEncoder().encode(dto) {
            defaults?.set(data, forKey: "activeSession")
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let timerUpdated = Notification.Name("timerUpdated")
    static let timerCompleted = Notification.Name("timerCompleted")
}
