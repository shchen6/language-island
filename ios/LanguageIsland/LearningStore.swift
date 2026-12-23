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
        // The Cantonese launch edition leaves the historical preference on disk.
        language = .cantonese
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

    var dailyGoal = max(1, UserDefaults.standard.object(forKey: "learning.dailyGoal") as? Int ?? 5) {
        didSet { UserDefaults.standard.set(dailyGoal, forKey: "learning.dailyGoal") }
    }

    var todayCount: Int {
        let today = Calendar.current.startOfDay(for: Date())
        return progress.dailyStudy?[today]?.count ?? 0
    }

    func visit(_ id: String) {
        var history = progress.recentEntryIDs ?? []
        history.removeAll { $0 == id }
        history.insert(id, at: 0)
        progress.recentEntryIDs = Array(history.prefix(100))
        saveProgress()
    }

    private func recordDay(_ id: String, at date: Date) {
        let key = Calendar.current.startOfDay(for: date)
        var days = progress.dailyStudy ?? [:]
        days[key, default: []].insert(id)
        progress.dailyStudy = days
    }

    func markLearned(_ id: String) {
        progress.learnedEntryIDs.insert(id)
        progress.lastStudiedAt = Date()
        recordDay(id, at: progress.lastStudiedAt ?? Date())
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

    func reviewQueue(at now: Date, wrongOnly: Bool, hasLifetime: Bool = false) -> [LearningEntry] {
        EditionContent.entries(hasLifetime: hasLifetime).filter { entry in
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
        recordDay(id, at: now)
        saveProgress()
    }

    private func saveProgress() {
        if let data = try? JSONEncoder().encode(progress) {
            UserDefaults.standard.set(data, forKey: "learning.progress")
        }
    }
}
