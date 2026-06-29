// MARK: - TylerClockApp.swift
// App entry point

import SwiftUI

@main
struct TylerClockApp: App {
    @StateObject private var timerService = TimerService.shared

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(timerService)
                .onAppear {
                    // Restore session on launch
                    TimerService.shared.restoreSession()
                    // Request notification permission
                    NotificationService.shared.requestAuthorization()
                }
        }
    }
}
