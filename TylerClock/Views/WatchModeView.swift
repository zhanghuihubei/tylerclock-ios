// MARK: - WatchModeView.swift
// Full-screen circular timer display (smartwatch-style)

import SwiftUI

struct WatchModeView: View {
    @EnvironmentObject var timerService: TimerService
    @State private var showControls = false
    @State private var controlsTimer: Timer?
    @State private var lastScale: CGFloat = 1.0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Large circular timer
                let size = min(geometry.size.width, geometry.size.height)
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)

                VStack(spacing: 20) {
                    // Circular progress ring
                    ZStack {
                        // Background circle
                        Circle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: size * 0.6, height: size * 0.6)

                        // Active circle with category color
                        if let session = timerService.activeSession {
                            Circle()
                                .trim(from: 0, to: 1.0 - progressFraction(session))
                                .stroke(
                                    session.color.flatMap { Color(hex: $0) } ?? .blue,
                                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                                )
                                .frame(width: size * 0.6, height: size * 0.6)
                                .rotationEffect(.degrees(-90))
                        }

                        // Center content
                        VStack(spacing: 8) {
                            if let session = timerService.activeSession {
                                Text(session.categoryName)
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)

                                Text(session.elapsedTimeFormatted())
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))

                                Text("剩余 \(session.remainingMinutes) 分钟")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                        }
                    }
                    .scaleEffect(watchScale)
                    .onTapGesture(count: 2) {
                        toggleControls()
                    }

                    // Control buttons (hidden by default, shown on long press)
                    if showControls {
                        HStack(spacing: 40) {
                            Button {
                                timerService.pauseOrResume()
                            } label: {
                                Image(systemName: timerService.activeSession?.isPaused ?? false ? "play.fill" : "pause.fill")
                                    .font(.title)
                                    .foregroundColor(.white)
                                    .frame(width: 60, height: 60)
                                    .background(Circle().fill(Color.blue.opacity(0.8)))
                            }

                            Button {
                                timerService.stopTimer()
                            } label: {
                                Image(systemName: "stop.fill")
                                    .font(.title)
                                    .foregroundColor(.white)
                                    .frame(width: 60, height: 60)
                                    .background(Circle().fill(Color.red.opacity(0.8)))
                            }
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .background(Color.black.edgesIgnoringSafeArea(.all))
        }
        .onAppear {
            setupControlsTimer()
        }
        .onDisappear {
            controlsTimer?.invalidate()
            controlsTimer = nil
        }
    }

    private var watchScale: CGFloat {
        guard let session = timerService.activeSession else { return 1.0 }
        let totalSeconds = Double(session.totalDurationMinutes * 60)
        let elapsed = Double(session.computedElapsedSeconds)
        let remaining = max(0, totalSeconds - elapsed)
        // Scale from 1.0 down to 0.1 as timer progresses
        let fraction = remaining / totalSeconds
        return 0.1 + 0.9 * fraction
    }

    private func progressFraction(_ session: TimerSession) -> Double {
        let totalSeconds = Double(session.totalDurationMinutes * 60)
        let elapsed = Double(session.computedElapsedSeconds)
        return min(1.0, elapsed / totalSeconds)
    }

    private func toggleControls() {
        showControls.toggle()
        if showControls {
            setupControlsTimer()
        } else {
            controlsTimer?.invalidate()
            controlsTimer = nil
        }
    }

    private func setupControlsTimer() {
        controlsTimer?.invalidate()
        let duration = SettingsService.shared.startConfirmDuration
        controlsTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { _ in
            // Controls stay visible until dismissed
        }
    }
}
