import Foundation
import Observation

enum AppTab: Hashable { case home, courses, practice, library, mine }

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
    private func saveProgress() {
        if let data = try? JSONEncoder().encode(progress) {
            UserDefaults.standard.set(data, forKey: "learning.progress")
        }
    }
}
