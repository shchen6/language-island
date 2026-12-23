import SwiftUI

struct ContentCreditsView: View {
    var body: some View {
        List {
            Section("随 App 提供的内容") {
                Text("入门学习内容与角色剧本来自语言小岛项目。正式课程仍在进行来源审查和语言审校。")
            }
            Section("词库开发来源") {
                Text("以下词典来源供开发核查。正式词库尚未使用这些数据。")
                source("粵典 · 公开词头和读音",
                       details: "words.hk。公开表声明公有领域，范围限于该词头和读音表。",
                       url: "https://words.hk/faiman/analysis/wordslist/")
                source("Rime Cantonese · 粤语",
                       details: "CanCLID。具体文件和上游权利待审核。",
                       url: "https://github.com/rime/rime-cantonese")
                source("JMdict · 日语",
                       details: "EDRDG 及贡献者。CC BY-SA 4.0，留在独立草稿区。",
                       url: "https://www.edrdg.org/edrdg/newlic.html")
                source("Kaikki · 韩语",
                       details: "英语维基词典贡献者及 Kaikki。数据快照的署名和分发义务待审核。",
                       url: "https://kaikki.org/dictionary/Korean/")
            }
        }
        .navigationTitle("数据来源与版权")
    }

    private func source(_ title: String, details: String, url: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let destination = URL(string: url) {
                Link(title, destination: destination)
            }
            Text(details).font(.footnote).foregroundStyle(.secondary)
        }
    }
}
