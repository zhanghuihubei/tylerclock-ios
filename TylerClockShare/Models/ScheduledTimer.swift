// MARK: - ScheduledTimer.swift
// Represents a timer that triggers at a scheduled time

import Foundation

// Bitmask for repeat days (Sunday=1, Monday=2, ..., Saturday=64)
struct WeekDays: OptionSet, Codable {
    let rawValue: Int
    static let sunday = WeekDays(rawValue: 1)
    static let monday = WeekDays(rawValue: 2)
    static let tuesday = WeekDays(rawValue: 4)
    static let wednesday = WeekDays(rawValue: 8)
    static let thursday = WeekDays(rawValue: 16)
    static let friday = WeekDays(rawValue: 32)
    static let saturday = WeekDays(rawValue: 64)
}

struct ScheduledTimer: Identifiable, Codable, Hashable {
    var id: Int64
    var categoryId: Int64
    var categoryName: String
    var durationMinutes: Int
    var scheduledTime: Date
    var isEnabled: Bool
    var isRepeating: Bool
    var repeatDays: WeekDays
    var createdTime: Date

    init(id: Int64 = 0, categoryId: Int64 = 0, categoryName: String = "", durationMinutes: Int = 0, scheduledTime: Date = Date()) {
        self.id = id
        self.categoryId = categoryId
        self.categoryName = categoryName
        self.durationMinutes = durationMinutes
        self.scheduledTime = scheduledTime
        self.isEnabled = true
        self.isRepeating = false
        self.repeatDays = []
        self.createdTime = Date()
    }

    // Calculate next trigger time if repeating and past
    func nextTriggerTime() -> Date? {
        guard isRepeating else { return nil }

        let calendar = Calendar.current
        let oneDay: DateComponents = [.day: 1]

        var candidate = scheduledTime
        while calendar.compare(candidate, to: Date(), toGranularity: .day) == .orderedAscending {
            candidate = calendar.date(byAdding: oneDay, to: candidate)!
            let weekdayBit: WeekDays
            let weekday = calendar.component(.weekday, from: candidate) // 1=Sunday, 2=Monday, ...
            switch weekday {
            case 1: weekdayBit = .sunday
            case 2: weekdayBit = .monday
            case 3: weekdayBit = .tuesday
            case 4: weekdayBit = .wednesday
            case 5: weekdayBit = .thursday
            case 6: weekdayBit = .friday
            case 7: weekdayBit = .saturday
            default: continue
            }
            if repeatDays.contains(weekdayBit) {
                return candidate
            }
        }
        return nil
    }

    static func == (lhs: ScheduledTimer, rhs: ScheduledTimer) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
