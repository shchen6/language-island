#if DEBUG
import Foundation
import SQLite3
import SwiftUI

private struct DraftDictionaryHit: Identifiable {
    let id: String
    let original: String
    let reading: String
    let chinese: String
}

private enum DraftDictionaryError: Error {
    case unreadable
}

private struct DraftDictionaryPack: Identifiable {
    let id: String
    let title: String
    let language: LearningLanguage

    static let available = [
        Self(id: "wordshk.draft", title: "粵典词头", language: .cantonese),
        Self(id: "rime.draft", title: "Rime 粤语词头", language: .cantonese),
        Self(id: "jmdict.draft", title: "JMdict", language: .japanese),
        Self(id: "korean.draft", title: "Kaikki 韩语", language: .korean),
    ]

    var bundledURL: URL? {
        Bundle.main.url(forResource: id, withExtension: "sqlite")
    }

    func search(_ query: String, in url: URL) throws -> [DraftDictionaryHit] {
        var connection: OpaquePointer?
        let opened = sqlite3_open_v2(url.path, &connection, SQLITE_OPEN_READONLY, nil)
        defer { sqlite3_close(connection) }
        guard opened == SQLITE_OK, let connection else { throw DraftDictionaryError.unreadable }
        let normalized = query.precomposedStringWithCompatibilityMapping.lowercased()
        let useIndex = normalized.unicodeScalars.count >= 3
        let sql = useIndex ? """
            SELECT e.id, e.original, e.reading, e.chinese
            FROM entry_search JOIN entries e ON e.id = entry_search.entry_id
            WHERE e.language = ? AND e.kind = 'dictionary' AND entry_search MATCH ?
            LIMIT 50
            """ : """
            SELECT id, original, reading, chinese FROM entries
            WHERE language = ? AND kind = 'dictionary'
            AND (instr(original, ?) > 0 OR instr(reading, ?) > 0 OR instr(chinese, ?) > 0)
            LIMIT 50
            """
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK else {
            throw DraftDictionaryError.unreadable
        }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        let bindings = useIndex
            ? [language.rawValue, "\"" + normalized.replacingOccurrences(of: "\"", with: "\"\"") + "\""]
            : [language.rawValue, normalized, normalized, normalized]
        for (index, value) in bindings.enumerated() {
            guard sqlite3_bind_text(statement, Int32(index + 1), value, -1, transient) == SQLITE_OK else {
                throw DraftDictionaryError.unreadable
            }
        }

        func column(_ index: Int32) -> String {
            sqlite3_column_text(statement, index).map { String(cString: $0) } ?? ""
        }

        var rows: [DraftDictionaryHit] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                rows.append(.init(id: column(0), original: column(1), reading: column(2), chinese: column(3)))
            case SQLITE_DONE:
                return rows
            default:
                throw DraftDictionaryError.unreadable
            }
        }
    }
}

struct DraftDictionaryView: View {
    let language: LearningLanguage
    @State private var query = ""
    @State private var hits: [DraftDictionaryHit] = []
    @State private var status = "输入词头或读音后搜索。"

    var body: some View {
        List {
            Section {
                TextField("词头或读音", text: $query)
                    .submitLabel(.search)
                    .onSubmit(search)
                Button("搜索") { search() }
            } footer: {
                Text("开发词典。来自独立来源的词头和读音仍待核查。")
            }
            if hits.isEmpty {
                Text(status).foregroundStyle(.secondary)
            }
            ForEach(hits) { hit in
                VStack(alignment: .leading, spacing: 6) {
                    Text(hit.original).font(.headline)
                    Text(hit.reading.isEmpty ? "读音待补充" : hit.reading)
                    if !hit.chinese.isEmpty { Text(hit.chinese).foregroundStyle(.secondary) }
                }
            }
        }
        .navigationTitle("\(language.displayName)词典预览")
    }

    private func search() {
        hits = []
        let input = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty, input.count <= 80 else {
            status = "请输入 1 至 80 个字符。"
            return
        }
        let packs = DraftDictionaryPack.available.filter { $0.language == language }
        guard let pack = packs.first(where: { $0.bundledURL != nil }), let url = pack.bundledURL else {
            status = "此构建未随附该语言的开发词典包。"
            return
        }
        do {
            hits = try pack.search(input, in: url)
            status = "在\(pack.title)中没有找到匹配词条。"
        } catch {
            status = "无法读取\(pack.title)。请用完整的开发词典包重新构建。"
        }
    }
}
#endif
