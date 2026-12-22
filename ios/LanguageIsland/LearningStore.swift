import Foundation
import Observation

enum AppTab: Hashable { case home, practice, library, companion, mine }

@MainActor
@Observable
final class LearningStore {
    var language: LearningLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "learning.language") }
    }
    var selectedTab: AppTab = .home
    var speechRate: Double = 0.42
    var searchText = ""
    var selectedCategory: String? = nil
    var progress = LearningProgress()

    init() {
        let saved = UserDefaults.standard.string(forKey: "learning.language")
        language = LearningLanguage(rawValue: saved ?? "yue") ?? .cantonese
        if let data = UserDefaults.standard.data(forKey: "learning.progress"),
           let decoded = try? JSONDecoder().decode(LearningProgress.self, from: data) {
            progress = decoded
        }
    }

    func switchLanguage(to newLanguage: LearningLanguage) {
        guard language != newLanguage else { return }
        language = newLanguage
        selectedCategory = nil
        searchText = ""
    }

    func markLearned(_ id: String) {
        progress.learnedEntryIDs.insert(id)
        progress.lastStudiedAt = Date()
        saveProgress()
    }
    func toggleFavorite(_ id: String) {
        if progress.favoriteEntryIDs.contains(id) { progress.favoriteEntryIDs.remove(id) }
        else { progress.favoriteEntryIDs.insert(id) }
        saveProgress()
    }
    func addToReview(_ id: String) {
        var cards = progress.reviewCards ?? [:]
        guard cards[id] == nil else { return }
        cards[id] = ReviewCard()
        progress.reviewCards = cards
        saveProgress()
    }

    func reviewQueue(at now: Date, wrongOnly: Bool) -> [LearningEntry] {
        StarterContent.entries(language: language).filter { entry in
            if wrongOnly { return progress.wrongEntryIDs.contains(entry.id) }
            guard let card = progress.reviewCards?[entry.id] else {
                return progress.wrongEntryIDs.contains(entry.id)
            }
            return card.dueAt <= now
        }
    }

    func recordReview(_ id: String, correct: Bool, at now: Date = Date()) {
        var cards = progress.reviewCards ?? [:]
        cards[id, default: ReviewCard()].answer(correct: correct, now: now)
        progress.reviewCards = cards
        if correct {
            progress.wrongEntryIDs.remove(id)
            progress.learnedEntryIDs.insert(id)
        } else {
            progress.wrongEntryIDs.insert(id)
        }
        progress.lastStudiedAt = now
        saveProgress()
    }

    private func saveProgress() {
        if let data = try? JSONEncoder().encode(progress) {
            UserDefaults.standard.set(data, forKey: "learning.progress")
        }
    }
}
