// MARK: - DatabaseService.swift
// SQLite wrapper for persistent storage

import Foundation
#if canImport(SQLite3)
import SQLite3
#else
import sqlite3
#endif

enum DatabaseError: Error {
    case sqlError(code: Int32)
    case notFound
    case duplicateName
}

final class DatabaseService {
    static let shared = DatabaseService()

    private var db: OpaquePointer?
    private let dbPath: String

    private init() {
        let fileManager = FileManager.default
        let documentsDir = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        dbPath = documentsDir.appendingPathComponent("tyler_clock.db").path

        openDatabase()
    }

    deinit {
        sqlite3_close(db)
    }

    // MARK: - Database Lifecycle

    private func openDatabase() {
        if sqlite3_open(dbPath, &db) != SQLITE_OK {
            print("Cannot open database: \(String(cString: sqlite3_errmsg(db)!))")
        }
        createTables()
    }

    private func createTables() {
        let categoriesSQL = """
        CREATE TABLE IF NOT EXISTS categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            duration_minutes INTEGER NOT NULL,
            created_time INTEGER NOT NULL,
            is_active INTEGER DEFAULT 0,
            color TEXT DEFAULT '#2196F3'
        )
        """

        let sessionsSQL = """
        CREATE TABLE IF NOT EXISTS timer_sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category_id INTEGER,
            category_name TEXT,
            total_duration_minutes INTEGER,
            elapsed_minutes INTEGER DEFAULT 0,
            elapsed_seconds INTEGER DEFAULT 0,
            start_time INTEGER,
            end_time INTEGER,
            is_running INTEGER DEFAULT 0,
            is_paused INTEGER DEFAULT 0,
            last_resume_date INTEGER DEFAULT 0
        )
        """

        let scheduledSQL = """
        CREATE TABLE IF NOT EXISTS scheduled_timers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category_id INTEGER,
            category_name TEXT,
            duration_minutes INTEGER,
            scheduled_time INTEGER,
            enabled INTEGER DEFAULT 1,
            repeating INTEGER DEFAULT 0,
            repeat_days INTEGER DEFAULT 0,
            created_time INTEGER
        )
        """

        executeSQL(categoriesSQL)
        executeSQL(sessionsSQL)
        executeSQL(scheduledSQL)
    }

    private func executeSQL(_ sql: String) {
        var errMsg: UnsafeMutablePointer<Int8>?
        if sqlite3_exec(db, sql, nil, nil, &errMsg) != SQLITE_OK {
            let message = errMsg != nil ? String(cString: errMsg!) : "unknown error"
            print("SQL error: \(message)")
            sqlite3_free(errMsg)
        }
    }

    // MARK: - Category Operations

    func insertCategory(_ category: Category) -> Int64 {
        let sql = "INSERT INTO categories (name, duration_minutes, created_time, is_active, color) VALUES (?, ?, ?, ?, ?)"
        guard let stmt = prepareStatement(sql) else { return -1 }

        bindString(stmt, category.name, at: 1)
        bindInt(stmt, Int64(category.durationMinutes), at: 2)
        bindInt(stmt, Int64(category.createdTime.timeIntervalSince1970), at: 3)
        bindInt(stmt, category.isActive ? 1 : 0, at: 4)
        bindString(stmt, category.color, at: 5)

        let result = stmt.step() == SQLITE_DONE ? sqlite3_last_insert_rowid(db) : -1
        finalizeStatement(stmt)
        return result
    }

    func getAllCategories() -> [Category] {
        let sql = "SELECT id, name, duration_minutes, created_time, is_active, color FROM categories ORDER BY created_time ASC"
        guard let stmt = prepareStatement(sql) else { return [] }

        var categories: [Category] = []
        while stmt.step() == SQLITE_ROW {
            if let cat = readCategory(from: stmt) {
                categories.append(cat)
            }
        }
        finalizeStatement(stmt)
        return categories
    }

    func getCategoryById(_ id: Int64) -> Category? {
        let sql = "SELECT id, name, duration_minutes, created_time, is_active, color FROM categories WHERE id = ?"
        guard let stmt = prepareStatement(sql) else { return nil }

        bindInt(stmt, id, at: 1)
        guard stmt.step() == SQLITE_ROW else {
            finalizeStatement(stmt)
            return nil
        }
        let category = readCategory(from: stmt)
        finalizeStatement(stmt)
        return category
    }

    func updateCategory(_ category: Category) -> Bool {
        let sql = "UPDATE categories SET name = ?, duration_minutes = ?, is_active = ?, color = ? WHERE id = ?"
        guard let stmt = prepareStatement(sql) else { return false }

        bindString(stmt, category.name, at: 1)
        bindInt(stmt, Int64(category.durationMinutes), at: 2)
        bindInt(stmt, category.isActive ? 1 : 0, at: 3)
        bindString(stmt, category.color, at: 4)
        bindInt(stmt, category.id, at: 5)

        let result = stmt.step() == SQLITE_DONE
        finalizeStatement(stmt)
        return result
    }

    func deleteCategory(_ id: Int64) {
        let sql = "DELETE FROM categories WHERE id = ?"
        guard let stmt = prepareStatement(sql) else { return }
        bindInt(stmt, id, at: 1)
        stmt.step()
        finalizeStatement(stmt)
    }

    func categoryExists(_ name: String, excluding id: Int64? = nil) -> Bool {
        let sql: String
        let stmt: PreparedStatement
        if let id = id {
            sql = "SELECT COUNT(*) FROM categories WHERE name = ? AND id != ?"
            stmt = prepareStatement(sql)!
            bindString(stmt, name, at: 1)
            bindInt(stmt, id, at: 2)
        } else {
            sql = "SELECT COUNT(*) FROM categories WHERE name = ?"
            stmt = prepareStatement(sql)!
            bindString(stmt, name, at: 1)
        }

        let result = stmt.step() == SQLITE_ROW
        let count = sqlite3_column_int(stmt.stmt, 0)
        finalizeStatement(stmt)
        return count > 0
    }

    // MARK: - Timer Session Operations

    func insertTimerSession(_ session: TimerSession) -> Int64 {
        let sql = """
        INSERT INTO timer_sessions
            (category_id, category_name, total_duration_minutes, elapsed_minutes, elapsed_seconds,
             start_time, end_time, is_running, is_paused, last_resume_date)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """
        guard let stmt = prepareStatement(sql) else { return -1 }

        bindInt(stmt, session.categoryId, at: 1)
        bindString(stmt, session.categoryName, at: 2)
        bindInt(stmt, Int64(session.totalDurationMinutes), at: 3)
        bindInt(stmt, Int64(session.elapsedMinutes), at: 4)
        bindInt(stmt, Int64(session.elapsedSeconds), at: 5)
        bindInt(stmt, Int64(session.startTime.timeIntervalSince1970), at: 6)
        bindInt(stmt, session.endTime?.timeIntervalSince1970 ?? 0, at: 7)
        bindInt(stmt, session.isRunning ? 1 : 0, at: 8)
        bindInt(stmt, session.isPaused ? 1 : 0, at: 9)
        bindInt(stmt, session.lastResumeDate?.timeIntervalSince1970 ?? 0, at: 10)

        let result = stmt.step() == SQLITE_DONE ? sqlite3_last_insert_rowid(db) : -1
        finalizeStatement(stmt)
        return result
    }

    func updateTimerSession(_ session: TimerSession) -> Bool {
        let sql = """
        UPDATE timer_sessions SET elapsed_minutes = ?, elapsed_seconds = ?, start_time = ?,
            end_time = ?, is_running = ?, is_paused = ?, last_resume_date = ?
        WHERE id = ?
        """
        guard let stmt = prepareStatement(sql) else { return false }

        bindInt(stmt, Int64(session.elapsedMinutes), at: 1)
        bindInt(stmt, Int64(session.elapsedSeconds), at: 2)
        bindInt(stmt, Int64(session.startTime.timeIntervalSince1970), at: 3)
        bindInt(stmt, session.endTime?.timeIntervalSince1970 ?? 0, at: 4)
        bindInt(stmt, session.isRunning ? 1 : 0, at: 5)
        bindInt(stmt, session.isPaused ? 1 : 0, at: 6)
        bindInt(stmt, session.lastResumeDate?.timeIntervalSince1970 ?? 0, at: 7)
        bindInt(stmt, session.id, at: 8)

        let result = stmt.step() == SQLITE_DONE
        finalizeStatement(stmt)
        return result
    }

    func getActiveTimerSession() -> TimerSession? {
        let sql = """
        SELECT id, category_id, category_name, total_duration_minutes, elapsed_minutes,
               elapsed_seconds, start_time, end_time, is_running, is_paused, last_resume_date
        FROM timer_sessions
        WHERE is_running = 1 OR is_paused = 1
        ORDER BY id DESC LIMIT 1
        """
        guard let stmt = prepareStatement(sql) else { return nil }

        guard stmt.step() == SQLITE_ROW else {
            finalizeStatement(stmt)
            return nil
        }
        let session = readTimerSession(from: stmt)
        finalizeStatement(stmt)
        return session
    }

    func stopAllActiveSessions() {
        let sql = """
        UPDATE timer_sessions SET is_running = 0, is_paused = 0, end_time = ?
        WHERE is_running = 1 OR is_paused = 1
        """
        guard let stmt = prepareStatement(sql) else { return }
        bindInt(stmt, Int64(Date().timeIntervalSince1970), at: 1)
        stmt.step()
        finalizeStatement(stmt)
    }

    // MARK: - Scheduled Timer Operations

    func insertScheduledTimer(_ timer: ScheduledTimer) -> Int64 {
        let sql = """
        INSERT INTO scheduled_timers
            (category_id, category_name, duration_minutes, scheduled_time, enabled, repeating, repeat_days, created_time)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """
        guard let stmt = prepareStatement(sql) else { return -1 }

        bindInt(stmt, timer.categoryId, at: 1)
        bindString(stmt, timer.categoryName, at: 2)
        bindInt(stmt, Int64(timer.durationMinutes), at: 3)
        bindInt(stmt, Int64(timer.scheduledTime.timeIntervalSince1970), at: 4)
        bindInt(stmt, timer.isEnabled ? 1 : 0, at: 5)
        bindInt(stmt, timer.isRepeating ? 1 : 0, at: 6)
        bindInt(stmt, Int64(timer.repeatDays.rawValue), at: 7)
        bindInt(stmt, Int64(timer.createdTime.timeIntervalSince1970), at: 8)

        let result = stmt.step() == SQLITE_DONE ? sqlite3_last_insert_rowid(db) : -1
        finalizeStatement(stmt)
        return result
    }

    func updateScheduledTimer(_ timer: ScheduledTimer) -> Bool {
        let sql = """
        UPDATE scheduled_timers SET category_id = ?, category_name = ?, duration_minutes = ?,
            scheduled_time = ?, enabled = ?, repeating = ?, repeat_days = ?
        WHERE id = ?
        """
        guard let stmt = prepareStatement(sql) else { return false }

        bindInt(stmt, timer.categoryId, at: 1)
        bindString(stmt, timer.categoryName, at: 2)
        bindInt(stmt, Int64(timer.durationMinutes), at: 3)
        bindInt(stmt, Int64(timer.scheduledTime.timeIntervalSince1970), at: 4)
        bindInt(stmt, timer.isEnabled ? 1 : 0, at: 5)
        bindInt(stmt, timer.isRepeating ? 1 : 0, at: 6)
        bindInt(stmt, Int64(timer.repeatDays.rawValue), at: 7)
        bindInt(stmt, timer.id, at: 8)

        let result = stmt.step() == SQLITE_DONE
        finalizeStatement(stmt)
        return result
    }

    func deleteScheduledTimer(_ id: Int64) {
        let sql = "DELETE FROM scheduled_timers WHERE id = ?"
        guard let stmt = prepareStatement(sql) else { return }
        bindInt(stmt, id, at: 1)
        stmt.step()
        finalizeStatement(stmt)
    }

    func getAllScheduledTimers() -> [ScheduledTimer] {
        let sql = "SELECT id, category_id, category_name, duration_minutes, scheduled_time, enabled, repeating, repeat_days, created_time FROM scheduled_timers ORDER BY scheduled_time ASC"
        guard let stmt = prepareStatement(sql) else { return [] }

        var timers: [ScheduledTimer] = []
        while stmt.step() == SQLITE_ROW {
            if let timer = readScheduledTimer(from: stmt) {
                timers.append(timer)
            }
        }
        finalizeStatement(stmt)
        return timers
    }

    func getAllEnabledScheduledTimers() -> [ScheduledTimer] {
        let sql = "SELECT id, category_id, category_name, duration_minutes, scheduled_time, enabled, repeating, repeat_days, created_time FROM scheduled_timers WHERE enabled = 1 ORDER BY scheduled_time ASC"
        guard let stmt = prepareStatement(sql) else { return [] }

        var timers: [ScheduledTimer] = []
        while stmt.step() == SQLITE_ROW {
            if let timer = readScheduledTimer(from: stmt) {
                timers.append(timer)
            }
        }
        finalizeStatement(stmt)
        return timers
    }

    // MARK: - Helpers

    private func prepareStatement(_ sql: String) -> PreparedStatement? {
        var stmt: OpaquePointer?
        return sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK ? PreparedStatement(stmt: stmt!) : nil
    }

    private func finalizeStatement(_ stmt: PreparedStatement) {
        stmt.finalize()
    }

    private func bindString(_ stmt: PreparedStatement, _ value: String, at index: Int) {
        stmt.bind(value, at: index)
    }

    private func bindInt(_ stmt: PreparedStatement, _ value: Int64, at index: Int) {
        stmt.bind(value, at: index)
    }

    private func readCategory(from stmt: PreparedStatement) -> Category? {
        let id = sqlite3_column_int64(stmt.stmt, 0)
        let name = sqlite3_column_text(stmt.stmt, 1)
        let duration = sqlite3_column_int(stmt.stmt, 2)
        let createdTime = sqlite3_column_int64(stmt.stmt, 3)
        let isActive = sqlite3_column_int(stmt.stmt, 4) == 1
        let color = sqlite3_column_text(stmt.stmt, 5)

        guard let nameStr = name, let colorPtr = color else { return nil }
        return Category(
            id: id,
            name: String(cString: nameStr),
            durationMinutes: Int(duration),
            createdTime: Date(timeIntervalSince1970: TimeInterval(createdTime)),
            isActive: isActive,
            color: String(cString: colorPtr)
        )
    }

    private func readTimerSession(from stmt: PreparedStatement) -> TimerSession? {
        let id = sqlite3_column_int64(stmt.stmt, 0)
        let categoryId = sqlite3_column_int64(stmt.stmt, 1)
        let catName = sqlite3_column_text(stmt.stmt, 2)
        let totalDur = sqlite3_column_int(stmt.stmt, 3)
        let elapsedMin = sqlite3_column_int(stmt.stmt, 4)
        let elapsedSec = sqlite3_column_int(stmt.stmt, 5)
        let startTime = sqlite3_column_int64(stmt.stmt, 6)
        let endTime = sqlite3_column_int64(stmt.stmt, 7)
        let isRunning = sqlite3_column_int(stmt.stmt, 8) == 1
        let isPaused = sqlite3_column_int(stmt.stmt, 9) == 1
        let lastResume = sqlite3_column_int64(stmt.stmt, 10)

        guard let catNamePtr = catName else { return nil }
        var session = TimerSession()
        session.id = id
        session.categoryId = categoryId
        session.categoryName = String(cString: catNamePtr)
        session.totalDurationMinutes = Int(totalDur)
        session.elapsedMinutes = Int(elapsedMin)
        session.elapsedSeconds = Int(elapsedSec)
        session.startTime = Date(timeIntervalSince1970: TimeInterval(startTime))
        if endTime > 0 {
            session.endTime = Date(timeIntervalSince1970: TimeInterval(endTime))
        }
        session.isRunning = isRunning
        session.isPaused = isPaused
        if lastResume > 0 {
            session.lastResumeDate = Date(timeIntervalSince1970: TimeInterval(lastResume))
        }
        return session
    }

    private func readScheduledTimer(from stmt: PreparedStatement) -> ScheduledTimer? {
        let id = sqlite3_column_int64(stmt.stmt, 0)
        let categoryId = sqlite3_column_int64(stmt.stmt, 1)
        let catName = sqlite3_column_text(stmt.stmt, 2)
        let duration = sqlite3_column_int(stmt.stmt, 3)
        let schedTime = sqlite3_column_int64(stmt.stmt, 4)
        let enabled = sqlite3_column_int(stmt.stmt, 5) == 1
        let repeating = sqlite3_column_int(stmt.stmt, 6) == 1
        let repeatDays = sqlite3_column_int(stmt.stmt, 7)
        let createdTime = sqlite3_column_int64(stmt.stmt, 8)

        guard let catNamePtr = catName else { return nil }
        var timer = ScheduledTimer()
        timer.id = id
        timer.categoryId = categoryId
        timer.categoryName = String(cString: catNamePtr)
        timer.durationMinutes = Int(duration)
        timer.scheduledTime = Date(timeIntervalSince1970: TimeInterval(schedTime))
        timer.isEnabled = enabled
        timer.isRepeating = repeating
        timer.repeatDays = WeekDays(rawValue: Int(repeatDays))
        timer.createdTime = Date(timeIntervalSince1970: TimeInterval(createdTime))
        return timer
    }
}

// Lightweight wrapper around sqlite3_stmt
struct PreparedStatement {
    let stmt: OpaquePointer

    func step() -> Int32 { return sqlite3_step(stmt) }
    func finalize() { sqlite3_finalize(stmt) }
    func bind(_ value: String, at index: Int) {
        sqlite3_bind_text(stmt, Int32(index), (value as NSString).utf8String, -1, nil)
    }
    func bind(_ value: Int64, at index: Int) {
        sqlite3_bind_int64(stmt, Int32(index), value)
    }
}
