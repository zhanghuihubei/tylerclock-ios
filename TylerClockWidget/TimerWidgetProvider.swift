// MARK: - TimerWidgetProvider.swift
// iOS Widget Extension for showing timer status on Home Screen / Lock Screen

import WidgetKit
import SwiftUI
import Foundation

private let widgetDefaults = UserDefaults(suiteName: "group.tylerclock.widget")

struct TimerWidgetEntry: TimelineEntry {
    let date: Date
    let family: WidgetFamily
    let hasActiveTimer: Bool
    let categoryName: String?
    let elapsedSeconds: Int?
    let totalMinutes: Int?
}

struct TimerWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> TimerWidgetEntry {
        TimerWidgetEntry(date: Date(), family: context.family, hasActiveTimer: false, categoryName: nil, elapsedSeconds: nil, totalMinutes: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (TimerWidgetEntry) -> ()) {
        let entry = loadWidgetEntry()
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TimerWidgetEntry>) -> ()) {
        let entry = loadWidgetEntry()
        let timeline = Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(60)))
        completion(timeline)
    }

    private func loadWidgetEntry() -> TimerWidgetEntry {
        guard let defaults = widgetDefaults,
              let data = defaults.data(forKey: "activeSession"),
              let session = try? JSONDecoder().decode(TimerSessionDTO.self, from: data) else {
            return TimerWidgetEntry(date: Date(), family: .systemSmall, hasActiveTimer: false, categoryName: nil, elapsedSeconds: nil, totalMinutes: nil)
        }

        // Compute live elapsed time if running
        let elapsed = session.isRunning && !session.isPaused
            ? session.savedElapsedSeconds + Int(Date().timeIntervalSince(session.lastResumeDate ?? session.startTime))
            : session.savedElapsedSeconds

        return TimerWidgetEntry(
            date: Date(),
            family: .systemSmall,
            hasActiveTimer: session.isRunning,
            categoryName: session.categoryName,
            elapsedSeconds: elapsed,
            totalMinutes: session.totalDurationMinutes
        )
    }
}

// Lightweight DTO for sharing via UserDefaults
private struct TimerSessionDTO: Codable {
    var categoryName: String
    var totalDurationMinutes: Int
    var savedElapsedSeconds: Int
    var isRunning: Bool
    var isPaused: Bool
    var startTime: TimeInterval
    var lastResumeDate: TimeInterval
}

struct TimerWidgetView: View {
    let entry: TimerWidgetProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("TylerClock")
                .font(.caption)
                .fontWeight(.bold)

            if entry.hasActiveTimer, let name = entry.categoryName, let total = entry.totalMinutes {
                Text(name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                if let elapsed = entry.elapsedSeconds {
                    let hours = elapsed / 3600
                    let minutes = (elapsed % 3600) / 60
                    let seconds = elapsed % 60
                    Text(String(format: "%02d:%02d:%02d", hours, minutes, seconds))
                        .font(.caption2)
                        .monospacedDigit()
                }
            } else {
                Text("No active timer")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct TimerWidget: Widget {
    let kind: String = "TimerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TimerWidgetProvider()) { entry in
            TimerWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

@main
struct TylerClockWidgetBundle: WidgetBundle {
    var body: some Widget {
        TimerWidget()
    }
}
