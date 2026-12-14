import AVFoundation
import Foundation

@MainActor
final class SpeechService: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private(set) var isSpeaking = false

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: LearningLanguage, rate: Float = AVSpeechUtteranceDefaultSpeechRate) {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        switch language {
        case .cantonese: utterance.voice = AVSpeechSynthesisVoice(language: "zh-HK")
        case .japanese: utterance.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        case .korean: utterance.voice = AVSpeechSynthesisVoice(language: "ko-KR")
        }
        utterance.rate = rate
        synthesizer.speak(utterance)
        isSpeaking = true
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
}
