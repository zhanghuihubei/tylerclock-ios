// MARK: - SpeechService.swift
// Voice recognition using Apple's Speech framework

import Foundation
import Speech
import AVFoundation

enum VoiceCommand: String {
    case stop = "停止", stopShort = "停", stopComplete = "结束", stopCancel = "取消", stopEnglish = "stop"
    case pause = "暂停", pauseEnglish = "pause"
    case resume = "继续", resumeEnglish = "resume"
}

@MainActor
final class SpeechService: ObservableObject {
    static let shared = SpeechService()

    @Published var isRecognizing = false
    @Published var partialResult: String = ""
    @Published var voiceMode: String = "OFF" // "WAKE_WORD_DETECTION", "ONLINE", "OFFLINE", "OFF"

    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    // Anti false-trigger
    private var stopConfirmCount = 0
    private let stopConfirmThreshold = 3
    private var lastPartialResult = ""
    private var lastVoiceStartTime: Date?
    private let dedupWindow: TimeInterval = 2.5
    private var lastStartedCategory: Int64?

    private init() {
        speechRecognizer = SFSpeechRecognizer(locale: Locale("zh-CN"))
    }

    deinit {
        stopListening()
    }

    // MARK: - Start Listening

    func startListening() {
        guard SFSpeechRecognizer.hasPermission else {
            voiceMode = "OFF"
            return
        }

        stopListening()

        guard let recognizer = SFSpeechRecognizer() else {
            voiceMode = "OFF"
            return
        }

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        recognitionRequest?.shouldReportPartial_results = true

        recognitionTask = recognizer.recognitionTask(with: recognitionRequest!, resultHandler: { [weak self] result, error in
            self?.handleRecognitionResult(result, error: error)
        })

        isRecognizing = true
        voiceMode = "ONLINE"
    }

    // MARK: - Stop Listening

    func stopListening() {
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        isRecognizing = false
        partialResult = ""
        stopConfirmCount = 0
        lastPartialResult = ""
    }

    // MARK: - Result Handling

    private func handleRecognitionResult(_ result: SFSpeechRecognitionResult?, error: Error?) {
        // Handle completion/error
        if result == nil {
            // Restart if still supposed to be listening
            if isRecognizing {
                startListening()
            }
            return
        }

        let bestTranscript = result?.bestTranscript.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !bestTranscript.isEmpty else { return }

        partialResult = bestTranscript

        // Check for stop command first (priority)
        if isExactStopCommand(bestTranscript) {
            stopConfirmCount += 1
            if stopConfirmCount >= stopConfirmThreshold {
                handleCommand(.stop)
                stopConfirmCount = 0
            }
            lastPartialResult = normalize(bestTranscript)
            return
        } else if bestTranscript != lastPartialResult {
            stopConfirmCount = 0
        }
        lastPartialResult = normalize(bestTranscript)

        // Check pause command
        if containsCommand(bestTranscript, [.pause, .pauseEnglish]) {
            handleCommand(.pause)
            return
        }

        // Check resume command
        if containsCommand(bestTranscript, [.resume, .resumeEnglish]) {
            handleCommand(.resume)
            return
        }

        // Try to match category name (start timer)
        if let category = matchCategoryByName(bestTranscript) {
            handleStartCategory(category)
            return
        }
    }

    // MARK: - Command Matching

    private func isExactStopCommand(_ text: String) -> Bool {
        let normalized = normalize(text)
        let exactCommands = ["停止", "停", "结束", "取消", "stop", "停止计时", "结束计时"]
        return exactCommands.contains(normalized) || (normalized.count <= 4 && containsAny(normalized, ["停止", "停", "结束", "取消"]))
    }

    private func containsCommand(_ text: String, _ commands: [VoiceCommand]) -> Bool {
        let normalized = normalize(text)
        return commands.contains(where: { normalized.contains($0.rawValue) })
    }

    private func normalize(_ text: String) -> String {
        text.replacingOccurrences(of: "。", with: "")
            .replacingOccurrences(of: "，", with: "")
            .replacingOccurrences(of: " ", with: "")
            .lowercased()
    }

    // MARK: - Category Matching

    private func matchCategoryByName(_ text: String) -> Category? {
        let normalized = normalize(text)
        let categories = DatabaseService.shared.getAllCategories()

        // Direct match
        if let cat = categories.first(where: { normalize($0.name) == normalized }) {
            return cat
        }

        // Contains match
        if let cat = categories.first(where: { normalize($0.name).contains(normalized) || normalized.contains(normalize($0.name)) }) {
            return cat
        }

        // Fuzzy: check if normalized text appears in any category name
        for cat in categories {
            let catNormalized = normalize(cat.name)
            if catNormalized.contains(normalized) || normalized.contains(catNormalized) {
                return cat
            }
        }

        return nil
    }

    // MARK: - Action Handlers

    private func handleCommand(_ command: VoiceCommand) {
        switch command {
        case .stop:
            TimerService.shared.stopTimer()
            partialResult = ""
        case .pause:
            TimerService.shared.pauseOrResume()
            partialResult = ""
        case .resume:
            TimerService.shared.pauseOrResume()
            partialResult = ""
        }
    }

    private func handleStartCategory(_ category: Category) {
        // Dedup check
        if let lastId = lastStartedCategory,
           lastId == category.id,
           let lastStart = lastVoiceStartTime,
           Date().timeIntervalSince(lastStart) < dedupWindow {
            return
        }

        lastStartedCategory = category.id
        lastVoiceStartTime = Date()
        TimerService.shared.startTimer(category: category)
        partialResult = ""
    }

    // MARK: - Permission

    private enum SFSpeechRecognizer {
        static var hasPermission: Bool {
            return SFSpeechRecognizer.authorizationStatus() == .authorized ||
                   SFSpeechRecognizer.authorizationStatus() == .restricted
        }
    }
}

private func containsAny(_ text: String, _ keywords: [String]) -> Bool {
    return keywords.contains { text.contains($0) }
}
