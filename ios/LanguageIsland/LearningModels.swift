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
}

struct LearningProgress: Codable {
    var learnedEntryIDs: Set<String> = []
    var favoriteEntryIDs: Set<String> = []
    var wrongEntryIDs: Set<String> = []
    var lastStudiedAt: Date?
}
