// MARK: - TimerCardView.swift
// Status card showing current timer state

import SwiftUI

struct TimerCardView: View {
    let session: TimerSession?
    let onPauseResume: () -> Void
    let onStop: () -> Void

    var body: some View {
        guard let session = session else { return AnyView(EmptyView()) }

        let isPaused = session.isPaused
        let elapsed = session.elapsedTimeFormatted()
        let remaining = session.remainingMinutes

        AnyView(
            VStack(spacing: 12) {
                // Category name
                Text(session.categoryName)
                    .font(.headline)
                    .fontWeight(.bold)

                // Elapsed time
                Text("已运行: \(elapsed)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                // Remaining time
                Text("剩余: \(remaining) 分钟")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                // Pause state indicator
                if isPaused {
                    Text("已暂停")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .padding(.vertical, 4)
                }

                // Buttons
                HStack(spacing: 20) {
                    Button {
                        onPauseResume()
                    } label: {
                        Label(isPaused ? "继续" : "暂停", systemImage: isPaused ? "play.fill" : "pause.fill")
                    }
                    .buttonStyle(.bordered)
                    .buttonVariant(isPaused ? .accent : .primary)

                    Button {
                        onStop()
                    } label: {
                        Label("停止", systemImage: "stop.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonVariant(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(radius: 4)
        )
    }
}

// MARK: - Button Variant Helper

enum ButtonVariant {
    case primary, secondary, accent
}

struct ButtonVariantStyle: ButtonStyle {
    let variant: ButtonVariant

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(colorForVariant)
            )
            .foregroundColor(.white)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }

    private var colorForVariant: Color {
        switch variant {
        case .primary: return Color(hex: "#2196F3")!
        case .secondary: return Color(hex: "#FF9800")!
        case .accent: return Color(hex: "#E91E63")!
        }
    }
}

extension ButtonStyle where Self == ButtonVariantStyle {
    static func buttonVariant(_ variant: ButtonVariant) -> some ButtonStyle {
        ButtonVariantStyle(variant: variant)
    }
}
