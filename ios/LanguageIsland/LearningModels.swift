import Foundation

enum LearningLanguage: String, CaseIterable, Identifiable, Codable, Hashable {
    case cantonese = "yue"
    case japanese = "ja"
    case korean = "ko"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .cantonese: "粤语"
        case .japanese: "日语"
        case .korean: "韩语"
        }
    }
    var isPrimary: Bool { self == .cantonese }
}

enum LearningContentKind: String, Codable, Hashable {
    case word, phrase, dialogue
}

struct LearningEntry: Identifiable, Codable, Hashable {
    let id: String
    let language: LearningLanguage
    let kind: LearningContentKind
    let category: String
    let original: String
    let pronunciation: String
    let chinese: String
    /// Stable explicit flag; do not infer free samples from array position.
    let isFreeSample: Bool
    var level: String? = nil
    var teaching: TeachingDetails? = nil
}

struct TeachingDetails: Codable, Hashable {
    let partOfSpeech: String?
    let scene: String?
    let region: String?
    let register: String?
    let frequency: String?
    let example: String?
    let exampleChinese: String?
    let sourceID: String?
    let reviewReference: String?
}

struct LearningProgress: Codable {
    var learnedEntryIDs: Set<String> = []
    var favoriteEntryIDs: Set<String> = []
    var wrongEntryIDs: Set<String> = []
    var lastStudiedAt: Date?
    var recentEntryIDs: [String]?
    var dailyStudy: [Date: Set<String>]?
    var reviewCards: [String: ReviewCard]?
}

struct ReviewCard: Codable {
    private(set) var consecutiveCorrect = 0
    private(set) var dueAt = Date.distantPast

    mutating func answer(correct: Bool, now: Date, calendar: Calendar = .current) {
        if correct {
            let intervals = [1, 3, 7, 14, 30]
            let days = intervals[min(consecutiveCorrect, intervals.count - 1)]
            consecutiveCorrect = min(consecutiveCorrect + 1, intervals.count)
            dueAt = calendar.date(byAdding: .day, value: days, to: now) ?? now
        } else {
            consecutiveCorrect = 0
            dueAt = now.addingTimeInterval(10 * 60)
        }
    }
}
