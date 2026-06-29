// MARK: - CategoryItemView.swift
// Single circular category item with long-press animation

import SwiftUI

struct CategoryItemView: View {
    let category: Category
    let isActive: Bool
    let isFocused: Bool
    let isLongPressing: Bool
    let progress: Double  // 0.0 to 1.0
    let onTap: () -> Void
    let onLongPress: () -> Void
    let onLongPressCancelled: () -> Void

    @State private var longPressDuration: TimeInterval = 0
    @State private var isLongPressActive = false
    @State private var scale: CGFloat = 1.0
    @State private var translation: CGSize = .zero
    @State private var progressValue: Double = 0.0
    @State private var showInternalName = false
    @State private var itemAlpha: Double = 1.0

    private let confirmDuration: TimeInterval = SettingsService.shared.startConfirmDuration

    var body: some View {
        ZStack {
            // Circle background
            Circle()
                .fill(category.swiftUIColor)
                .frame(width: 100, height: 100)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                )

            // Internal name (shown during long press / active timer)
            if showInternalName {
                Text(category.name)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(4)
            }
        }
        .scaleEffect(scale)
        .opacity(itemAlpha)
        .gesture(longPressGesture)
        .onChange(of: isActive) { _, newValue in
            if newValue {
                activateActiveState()
            }
        }
        .onChange(of: isFocused) { _, newValue in
            if newValue {
                focusItem()
            }
        }
        .onChange(of: isLongPressing) { _, newValue in
            if newValue {
                startLongPressAnimation()
            } else {
                resetLongPressAnimation()
            }
        }
        .onChange(of: progress) { _, newProgress in
            progressValue = newProgress
        }
    }

    // MARK: - Gesture

    private var longPressGesture: some Gesture {
        LongPressGesture(minimumDuration: confirmDuration)
            .sequenced(before: DragGesture())
            .onChanged { value in
                switch value {
                case .second(true):
                    // Long press completed
                    isLongPressActive = true
                    withAnimation(.easeInOut(duration: 0.3)) {
                        scale = 3.0
                        showInternalName = true
                        itemAlpha = 1.0
                    }
                    // Animate progress ring
                    animateProgress()
                case .second(false):
                    // Drag started but long press not complete
                    break
                default:
                    break
                }
            }
            .onEnded { value in
                switch value {
                case .second(true):
                    onLongPress()
                default:
                    break
                }
            }
    }

    // MARK: - Animations

    private func startLongPressAnimation() {
        isLongPressActive = true
        withAnimation(.easeOut(duration: 0.3)) {
            scale = 3.0
            showInternalName = true
            itemAlpha = 1.0
        }
        animateProgress()
    }

    private func animateProgress() {
        // Simulate progress ring filling during long press
        progressValue = 0.0
        withAnimation(.linear(duration: confirmDuration)) {
            progressValue = 1.0
        }
        // Trigger haptic feedback on completion
        DispatchQueue.main.asyncAfter(deadline: .now() + confirmDuration) {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func resetLongPressAnimation() {
        isLongPressActive = false
        if !isActive {
            withAnimation(.easeInOut(duration: 0.2)) {
                scale = 1.0
                showInternalName = false
                itemAlpha = 1.0
                progressValue = 0.0
            }
        }
    }

    private func activateActiveState() {
        withAnimation(.easeOut(duration: 0.3)) {
            scale = 3.0
            showInternalName = true
            itemAlpha = 1.0
        }
    }

    private func focusItem() {
        withAnimation(.easeInOut(duration: 0.2)) {
            itemAlpha = 1.0
            scale = 3.0
            showInternalName = true
        }
    }
}

// MARK: - Circular Progress Ring Overlay

struct CircularProgressOverlay: View {
    let progress: Double
    let color: String

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: 4)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    Color.green,
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 110, height: 110)
        .allowsHitTesting(false)
    }
}
