import Foundation
import SwiftUI

private struct DictionaryLicenseNotice: Decodable, Identifiable {
    let id: String
    let project: String
    let author: String
    let version: String
    let url: URL
    let license: String
    let licenseEvidence: URL
    let attribution: String
    let obligations: String
    let modifications: String
    let distribution: String
    let scope: String
}

struct ContentCreditsView: View {
    private var notices: [DictionaryLicenseNotice]? {
        guard let url = Bundle.main.url(forResource: "dictionary-license-notices", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([DictionaryLicenseNotice].self, from: data)
    }

    var body: some View {
        List {
            Section("随 App 提供的内容") {
                Text("入门学习内容与角色剧本来自语言小岛项目。正式课程仍在进行来源审查和语言审校。")
            }
            Section("第三方词库") {
                if let notices {
                    if notices.isEmpty {
                        Text("当前构建无第三方商业词库。")
                    }
                    ForEach(notices) { notice in
                        VStack(alignment: .leading, spacing: 6) {
                            Link(notice.project, destination: notice.url)
                            Text("\(notice.author) · \(notice.version)")
                            Link(notice.license, destination: notice.licenseEvidence)
                            Text(notice.scope)
                            Text(notice.attribution)
                            Text(notice.obligations)
                            Text(notice.modifications)
                            Text(notice.distribution)
                        }
                    }
                } else {
                    Text("暂时无法读取第三方词库版权声明。")
                }
            }
        }
        .navigationTitle("数据来源与版权")
    }
}
