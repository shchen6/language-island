import CryptoKit
import Foundation
import SQLite3

enum EditionContent {
    static let approved: [LearningEntry] = loadApproved()
    static var hasApprovedPaidEntries: Bool { approved.contains { !$0.isFreeSample } }

    static func entries(kind: LearningContentKind? = nil, hasLifetime: Bool = false) -> [LearningEntry] {
        let available: [LearningEntry]
        #if DEBUG
        available = approved.isEmpty ? StarterContent.entries(language: .cantonese) : approved
        #else
        available = approved
        #endif
        return available.filter { ($0.isFreeSample || hasLifetime) && (kind == nil || $0.kind == kind) }
    }

    private struct Manifest: Decodable {
        let releaseGate: String
        let approvedNativeFiles: [String: String]?
        let approvedPackInputs: [String]?
    }

    private static func loadApproved() -> [LearningEntry] {
        guard let manifestURL = Bundle.main.url(forResource: "commercial-content-manifest", withExtension: "json"),
              let databaseURL = Bundle.main.url(forResource: "yue-commercial", withExtension: "sqlite"),
              let manifestData = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(Manifest.self, from: manifestData),
              manifest.releaseGate == "APPROVED",
              let digest = manifest.approvedNativeFiles?["Resources/yue-commercial.sqlite"],
              let bytes = try? Data(contentsOf: databaseURL, options: [.mappedIfSafe]),
              SHA256.hash(data: bytes).map({ String(format: "%02x", $0) }).joined() == digest
        else { return [] }

        var database: OpaquePointer?
        defer { sqlite3_close(database) }
        guard sqlite3_open_v2(databaseURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            return []
        }
        var metadata: OpaquePointer?
        let metadataQuery = "SELECT value FROM pack_metadata WHERE key = 'distribution' OR key = 'input_sha256' ORDER BY key"
        defer { sqlite3_finalize(metadata) }
        guard sqlite3_prepare_v2(database, metadataQuery, -1, &metadata, nil) == SQLITE_OK,
              sqlite3_step(metadata) == SQLITE_ROW, text(metadata, 0) == "release",
              sqlite3_step(metadata) == SQLITE_ROW,
              manifest.approvedPackInputs?.contains(text(metadata, 0)) == true else { return [] }

        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        let query = """
            SELECT id, kind, level, original, reading, chinese, is_free, teaching_json, source_id, review_ref
            FROM entries
            WHERE language = 'yue' AND review_status = 'reviewed' AND review_ref <> ''
                AND kind IN ('word', 'phrase', 'example')
            ORDER BY id
            """
        guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK else { return [] }
        var result: [LearningEntry] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                let kind: LearningContentKind = text(statement, 1) == "word" ? .word : .phrase
                let details = (try? JSONSerialization.jsonObject(with: Data(text(statement, 7).utf8)))
                    as? [String: String] ?? [:]
                result.append(LearningEntry(
                    id: text(statement, 0), language: .cantonese, kind: kind,
                    category: details["scene"] ?? text(statement, 2), original: text(statement, 3),
                    pronunciation: text(statement, 4), chinese: text(statement, 5),
                    isFreeSample: sqlite3_column_int(statement, 6) == 1, level: text(statement, 2),
                    teaching: TeachingDetails(
                        partOfSpeech: details["partOfSpeech"], scene: details["scene"],
                        region: details["region"], register: details["register"], frequency: details["frequency"],
                        example: details["example"], exampleChinese: details["exampleChinese"],
                        sourceID: text(statement, 8), reviewReference: text(statement, 9)
                    )
                ))
            case SQLITE_DONE:
                return result
            default:
                return []
            }
        }
    }

    private static func text(_ statement: OpaquePointer?, _ column: Int32) -> String {
        guard let value = sqlite3_column_text(statement, column) else { return "" }
        return String(cString: value)
    }
}
