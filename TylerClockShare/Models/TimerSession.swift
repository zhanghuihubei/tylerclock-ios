// MARK: - TimerSession.swift
// Tracks the state of an active timer session

import Foundation

struct TimerSession: Identifiable, Codable, Hashable {
    var id: Int64
    var categoryId: Int64
    var categoryName: String
    var totalDurationMinutes: Int
    var elapsedSeconds: Int
    var startTime: Date
    var endTime: Date?
    var isRunning: Bool
    var isPaused: Bool
    var lastResumeDate: Date?  // Equivalent to Android's lastResumeElapsedRealtime

    init(id: Int64 = 0, categoryId: Int64 = 0, categoryName: String = "", totalDurationMinutes: Int = 0) {
        self.id = id
        self.categoryId = categoryId
        self.categoryName = categoryName
        self.totalDurationMinutes = totalDurationMinutes
        self.elapsedSeconds = 0
        self.startTime = Date()
        self.isRunning = false
        self.isPaused = false
    }

    // Computed: actual elapsed seconds including live delta when running
    var computedElapsedSeconds: Int {
        guard isRunning && !isPaused, let resumeDate = lastResumeDate else {
            return elapsedSeconds
        }
        let delta = Int(Date().timeIntervalSince(resumeDate))
        return elapsedSeconds + delta
    }

    var isCompleted: Bool {
        computedElapsedSeconds >= totalDurationMinutes * 60
    }

    var remainingMinutes: Int {
        max(0, totalDurationMinutes - elapsedMinutes)
    }

    var elapsedMinutes: Int {
        computedElapsedSeconds / 60
    }

    // Category color looked up from DB (since session stores categoryId)
    var color: String? {
        DatabaseService.shared.getCategoryById(categoryId)?.color
    }

    func elapsedTimeFormatted() -> String {
        let total = computedElapsedSeconds
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    mutating func resume() {
        isPaused = false
        isRunning = true
        lastResumeDate = Date()
    }

    mutating func pause() {
        elapsedSeconds = computedElapsedSeconds
        isPaused = true
        isRunning = false
        lastResumeDate = nil
    }

    mutating func stop() {
        isRunning = false
        isPaused = false
        endTime = Date()
        lastResumeDate = nil
    }

    // MARK: - Hashable

    static func == (lhs: TimerSession, rhs: TimerSession) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
