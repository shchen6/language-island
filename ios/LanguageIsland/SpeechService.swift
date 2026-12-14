import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class SpeechService: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private(set) var isSpeaking = false
    private(set) var status = ""

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: LearningLanguage, rate: Float = AVSpeechUtteranceDefaultSpeechRate) {
        stop()
        let locale: String
        switch language {
        case .cantonese: locale = "zh-HK"
        case .japanese: locale = "ja-JP"
        case .korean: locale = "ko-KR"
        }
        guard let voice = AVSpeechSynthesisVoice(language: locale) else {
            status = "这台设备暂未提供\(language.displayName)语音。请在 iPhone 设置中检查语音资源；不会用其他语言代替。"
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode:.spokenAudio, options:[.defaultToSpeaker,.allowBluetoothA2DP])
            try session.setActive(true)
        } catch {
            status = "音频输出初始化失败，请检查设备声音设置。"
            return
        }
        let utterance = AVSpeechUtterance(string:text)
        utterance.voice = voice
        utterance.rate = rate
        synthesizer.speak(utterance)
        isSpeaking = true
        status = ""
    }

    func stop() {
        synthesizer.stopSpeaking(at:.immediate)
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
}
