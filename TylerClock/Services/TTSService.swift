// MARK: - TTSService.swift
// Text-to-Speech using AVSpeechSynthesizer

import Foundation
import AVFoundation

final class TTSService {
    static let shared = TTSService()

    private let synthesizer = AVSpeechSynthesizer()
    private var isInitialized = false

    private init() {
        synthesizer.delegate = self
        // Prefer Chinese voice
        let voices = AVSpeechSynthesisVoice.speechVoices()
        if let zhVoice = voices.first(where: { $0.language.hasPrefix("zh") }) {
            print("Using TTS voice: \(zhVoice.identifier)")
        }
    }

    func speak(_ text: String, utteranceId: String? = nil) {
        guard !text.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)

        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = 0.5 // Moderate speed for clarity
        utterance.volume = 1.0

        // Try to use Chinese voice
        if let zhVoice = AVSpeechSynthesisVoice(language: "zh-CN") {
            utterance.voice = zhVoice
        }

        synthesizer.speak(utterance)
    }
}

extension TTSService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didSpeak utterance: AVSpeechUtterance) {
        isInitialized = true
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        // Ready for next utterance
    }
}
