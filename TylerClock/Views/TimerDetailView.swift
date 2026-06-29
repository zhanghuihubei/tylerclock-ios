// MARK: - TimerDetailView.swift
// Detailed timer view with large circular progress

import SwiftUI

struct TimerDetailView: View {
    @EnvironmentObject var timerService: TimerService
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            if let session = timerService.activeSession {
                // Large circular progress
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(0.15))
                        .frame(width: 250, height: 250)

                    Circle()
                        .trim(from: 0, to: 1.0 - progressFraction(session))
                        .stroke(
                            session.color.flatMap { Color(hex: $0) } ?? .green,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 250, height: 250)
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 8) {
                        Text(session.categoryName)
                            .font(.title)
                            .fontWeight(.bold)

                        Text(session.elapsedTimeFormatted())
                            .font(.system(.title, design: .monospaced))
                            .fontWeight(.semibold)

                        Text("剩余 \(session.remainingMinutes) 分钟")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        if session.isPaused {
                            Text("已暂停")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                }

                // Controls
                HStack(spacing: 40) {
                    Button {
                        timerService.pauseOrResume()
                    } label: {
                        Image(systemName: session.isPaused ? "play.circle.fill" : "pause.circle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(session.isPaused ? .green : .orange)
                    }

                    Button {
                        timerService.stopTimer()
                        dismiss()
                    } label: {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.red)
                    }
                }
            } else {
                Text("没有活动的计时器")
                    .font(.title2)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .navigationTitle("计时详情")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("完成") { dismiss() }
            }
        }
    }

    private func progressFraction(_ session: TimerSession) -> Double {
        let totalSeconds = Double(session.totalDurationMinutes * 60)
        let elapsed = Double(session.computedElapsedSeconds)
        return min(1.0, elapsed / totalSeconds)
    }
}
