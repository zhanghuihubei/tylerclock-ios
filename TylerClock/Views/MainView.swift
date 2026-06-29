// MARK: - MainView.swift
// Main screen: title, timer card, category grid, bottom bar

import SwiftUI

struct MainView: View {
    @EnvironmentObject var timerService: TimerService
    @State private var categories: [Category] = []
    @State private var showSettings = false
    @State private var showCategoryManage = false
    @State private var longPressingCategoryId: Int64? = nil
    @State private var longPressProgress: Double = 0.0
    @State private var watchMode: Bool = false

    var body: some View {
        Group {
            if watchMode {
                WatchModeView()
            } else {
                VStack(spacing: 0) {
                    // Title bar
                    Text("TylerClock")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .padding(.top, 16)
                        .padding(.bottom, 8)

                    // Timer status card
                    TimerCardView(
                        session: timerService.activeSession,
                        onPauseResume: { timerService.pauseOrResume() },
                        onStop: { timerService.stopTimer() }
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                    // Category grid
                    CategoryGridView(
                        categories: categories,
                        activeCategoryId: timerService.activeSession?.categoryId,
                        focusedCategoryId: nil,
                        longPressingCategoryId: $longPressingCategoryId,
                        longPressProgress: $longPressProgress
                    ) { category in
                        timerService.startTimer(category: category)
                        longPressingCategoryId = nil
                    }
                    .frame(maxHeight: .infinity)

                    // Bottom bar
                    HStack(spacing: 20) {
                        // Voice button (placeholder for Phase 5)
                        Button {
                            // Voice control placeholder
                        } label: {
                            Label("语音", systemImage: "mic.fill")
                                .font(.title3)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonVariant(.accent)
                        .controlSize(.large)

                        Spacer()

                        // Settings button
                        Button {
                            showSettings = true
                        } label: {
                            Label("设置", systemImage: "gearshape.fill")
                                .font(.title3)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonVariant(.primary)
                        .controlSize(.large)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
                .sheet(isPresented: $showSettings) {
                    SettingsView()
                }
            }
        }
        .onAppear {
            loadCategories()
            watchMode = SettingsService.shared.isWatchModeEnabled
        }
        .onChange(of: watchMode) { _, newValue in
            watchMode = newValue
        }
    }

    private func loadCategories() {
        categories = DatabaseService.shared.getAllCategories()
        // Sort by color rank, then duration, then created time
        categories.sort { a, b in
            let rankA = categorySortRank(color: a.color)
            let rankB = categorySortRank(color: b.color)
            if rankA != rankB { return rankA < rankB }
            if a.durationMinutes != b.durationMinutes { return a.durationMinutes < b.durationMinutes }
            return a.createdTime < b.createdTime
        }
    }
}
