import Foundation
import Observation

@MainActor
@Observable
final class LearningStore {
    var language: LearningLanguage = .cantonese
    var selectedTab: AppTab = .home
    var searchText = ""
    var selectedCategory = "全部"
    var showChinese = true
    var speechRate = 0.42
    var favorites: Set<String> = []
    var learned: Set<String> = []

    func switchLanguage(to newLanguage: LearningLanguage) {
        language = newLanguage
        selectedCategory = "全部"
        searchText = ""
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case home = "首页", courses = "课程", practice = "练习", library = "词库", mine = "我的"
    var id: String { rawValue }
}
