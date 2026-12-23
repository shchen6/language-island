#if DEBUG
import SwiftUI

struct TonePracticeView: View {
    private struct Sound: Identifiable {
        let word: String
        let reading: String
        var id: String { reading }
    }

    private let pairs = [
        [Sound(word: "詩", reading: "si1"), Sound(word: "史", reading: "si2")],
        [Sound(word: "試", reading: "si3"), Sound(word: "事", reading: "si6")],
        [Sound(word: "時", reading: "si4"), Sound(word: "市", reading: "si5")],
    ]
    @State private var speech = SpeechService()
    @State private var round = 0
    @State private var solution = 0
    @State private var answer: Int?

    var body: some View {
        List {
            Section("听音选择声调") {
                Button("播放题目", systemImage: "speaker.wave.2") {
                    speech.speak(pairs[round][solution].word, language: .cantonese)
                }
                ForEach(pairs[round].indices, id: \.self) { index in
                    Button(pairs[round][index].reading) { answer = index }
                        .disabled(answer != nil)
                }
                if let answer {
                    let sound = pairs[round][solution]
                    Text(answer == solution ? "选对了 · \(sound.word) \(sound.reading)"
                         : "再听一次 · \(sound.word) \(sound.reading)")
                    Button("下一组") {
                        speech.stop()
                        round = (round + 1) % pairs.count
                        solution = Int.random(in: 0..<2)
                        self.answer = nil
                    }
                }
                if !speech.status.isEmpty { Text(speech.status).font(.footnote) }
            }
        }
        .navigationTitle("声调辨析")
        .onAppear { if answer == nil { solution = Int.random(in: 0..<2) } }
        .onDisappear { speech.stop() }
    }
}
#endif
