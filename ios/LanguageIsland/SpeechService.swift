import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class SpeechService: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var activeUtterance: AVSpeechUtterance?
    private var queuedUtterances: [AVSpeechUtterance] = []
    private var repeats = false
    private(set) var isSpeaking = false
    private(set) var status = ""

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: LearningLanguage, rate: Float = AVSpeechUtteranceDefaultSpeechRate) {
        speak([text], language: language, rate: rate)
    }

    func speak(_ lines: [String], language: LearningLanguage,
               rate: Float = AVSpeechUtteranceDefaultSpeechRate, repeats: Bool = false) {
        stop()
        guard !lines.isEmpty else { return }
        let locales: [String]
        switch language {
        case .cantonese: locales = ["yue-HK", "zh-HK"]
        case .japanese: locales = ["ja-JP"]
        case .korean: locales = ["ko-KR"]
        }
        let voices = AVSpeechSynthesisVoice.speechVoices()
        guard let voice = locales.lazy.compactMap({ locale in
            voices.filter { $0.language.caseInsensitiveCompare(locale) == .orderedSame }
                .max { $0.quality.rawValue < $1.quality.rawValue }
        }).first else {
            status = "这台设备暂未提供\(language.displayName)语音。请在 iPhone 设置中检查语音资源；不会用其他语言代替。"
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode:.spokenAudio, options:[])
            try session.setActive(true)
        } catch {
            status = "音频输出初始化失败，请检查设备声音设置。"
            return
        }
        queuedUtterances = lines.map { text in
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = voice
            utterance.rate = rate
            utterance.postUtteranceDelay = 0.25
            return utterance
        }
        self.repeats = repeats && lines.count == 1
        status = ""
        playNext()
    }

    private func playNext() {
        guard !queuedUtterances.isEmpty else {
            activeUtterance = nil
            isSpeaking = false
            return
        }
        let utterance = queuedUtterances.removeFirst()
        activeUtterance = utterance
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        activeUtterance = nil
        queuedUtterances.removeAll()
        repeats = false
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard utterance === activeUtterance else { return }
        if repeats {
            let next = AVSpeechUtterance(string: utterance.speechString)
            next.voice = utterance.voice
            next.rate = utterance.rate
            next.preUtteranceDelay = 0.6
            queuedUtterances.append(next)
        }
        playNext()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        guard utterance === activeUtterance else { return }
        activeUtterance = nil
        queuedUtterances.removeAll()
        repeats = false
        isSpeaking = false
    }
}
