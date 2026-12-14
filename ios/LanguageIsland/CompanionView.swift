import SwiftUI

struct Companion: Identifiable {
    let id: String
    let language: LearningLanguage
    let name: String
    let personality: String
    let symbol: String
    static let all: [Companion] = [
        .init(id:"y1",language:.cantonese,name:"阿朗",personality:"幽默健谈",symbol:"sun.max"),
        .init(id:"y2",language:.cantonese,name:"阿晴",personality:"温柔耐心",symbol:"heart"),
        .init(id:"y3",language:.cantonese,name:"阿杰",personality:"成熟稳重",symbol:"briefcase"),
        .init(id:"y4",language:.cantonese,name:"琪琪",personality:"活泼开朗",symbol:"sparkles"),
        .init(id:"j1",language:.japanese,name:"小樱",personality:"温柔亲切",symbol:"heart"),
        .init(id:"j2",language:.japanese,name:"悠斗",personality:"阳光健谈",symbol:"sun.max"),
        .init(id:"j3",language:.japanese,name:"美咲",personality:"认真细致",symbol:"briefcase"),
        .init(id:"j4",language:.japanese,name:"莲",personality:"幽默随和",symbol:"sparkles"),
        .init(id:"k1",language:.korean,name:"智恩",personality:"温柔耐心",symbol:"heart"),
        .init(id:"k2",language:.korean,name:"俊宇",personality:"活泼幽默",symbol:"sun.max"),
        .init(id:"k3",language:.korean,name:"秀妍",personality:"干练成熟",symbol:"briefcase"),
        .init(id:"k4",language:.korean,name:"民浩",personality:"热情开朗",symbol:"sparkles")
    ]
}
struct CompanionLine: Hashable {
    let original: String
    let chinese: String
}
struct CompanionBranch: Identifiable {
    let id: Int
    let answer: CompanionLine
    let reply: CompanionLine
}
struct CompanionScene: Identifiable {
    let id: String
    let language: LearningLanguage
    let title: String
    let opening: CompanionLine
    let branches: [CompanionBranch]
    static let samples: [CompanionScene] = [
        .init(id:"y-day",language:.cantonese,title:"朋友闲聊",opening:.init(original:"你今日過得點呀？",chinese:"你今天过得怎么样？"),branches:[
            .init(id:0,answer:.init(original:"幾好呀，啱啱收工。",chinese:"挺好的，刚下班。"),reply:.init(original:"咁今晚有咩節目呀？",chinese:"那今晚有什么安排？")),
            .init(id:1,answer:.init(original:"好攰呀，今日好多嘢做。",chinese:"好累，今天很多事做。"),reply:.init(original:"辛苦晒，早啲休息啦。",chinese:"辛苦了，早点休息吧。"))]),
        .init(id:"j-day",language:.japanese,title:"朋友闲聊",opening:.init(original:"今日はどうだった？",chinese:"今天过得怎么样？"),branches:[
            .init(id:0,answer:.init(original:"楽しかったよ。",chinese:"很开心。"),reply:.init(original:"よかったね！",chinese:"太好了！")),
            .init(id:1,answer:.init(original:"ちょっと疲れた。",chinese:"有点累。"),reply:.init(original:"ゆっくり休んでね。",chinese:"好好休息哦。"))]),
        .init(id:"k-day",language:.korean,title:"朋友闲聊",opening:.init(original:"오늘 하루 어땠어?",chinese:"今天过得怎么样？"),branches:[
            .init(id:0,answer:.init(original:"정말 좋았어.",chinese:"真的挺好。"),reply:.init(original:"다행이다!",chinese:"太好了！")),
            .init(id:1,answer:.init(original:"좀 피곤했어.",chinese:"有点累。"),reply:.init(original:"푹 쉬어.",chinese:"好好休息。"))])
    ]
}
struct CompanionGallery: View {
    @Environment(LearningStore.self) private var learning
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:16) {
                LanguagePicker()
                Text("选择口语伙伴").font(.title2.bold())
                Text("离线情景陪练 · 预设互动对话").font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:12) {
                    ForEach(Companion.all.filter{$0.language == learning.language}) { person in
                        NavigationLink {
                            CompanionScenes(person:person)
                        } label: {
                            VStack(spacing:10) {
                                Image(systemName:person.symbol).font(.largeTitle).foregroundStyle(.green)
                                Text(person.name).font(.headline)
                                Text(person.personality).font(.caption).foregroundStyle(.secondary)
                            }.frame(maxWidth:.infinity).padding(24)
                            .background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius:20))
                        }.buttonStyle(.plain)
                    }
                }
            }.padding()
        }.navigationTitle("角色口语陪练")
    }
}
struct CompanionScenes: View {
    let person: Companion
    var body: some View {
        List(CompanionScene.samples.filter{$0.language == person.language}) { scene in
            NavigationLink(scene.title) { CompanionChat(person:person,scene:scene) }
        }.navigationTitle(person.name)
    }
}
struct CompanionChat: View {
    let person: Companion
    let scene: CompanionScene
    @State private var chosen: CompanionBranch?
    @State private var chinese = true
    @State private var speech = SpeechService()
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:16) {
                Toggle("显示中文",isOn:$chinese)
                bubble(scene.opening)
                if let chosen {
                    bubble(chosen.answer)
                    bubble(chosen.reply)
                    Button("重新练习") { speech.stop(); self.chosen = nil }.buttonStyle(.bordered)
                } else {
                    Text("选择回答").font(.headline)
                    ForEach(scene.branches) { branch in
                        Button {
                            chosen = branch
                            speech.speak(branch.reply.original,language:scene.language)
                        } label: {
                            VStack(alignment:.leading) {
                                Text(branch.answer.original)
                                if chinese { Text(branch.answer.chinese).font(.caption) }
                            }.frame(maxWidth:.infinity,alignment:.leading)
                        }.buttonStyle(.bordered)
                    }
                }
            }.padding()
        }.navigationTitle(person.name).onDisappear { speech.stop() }
    }
    private func bubble(_ line: CompanionLine) -> some View {
        VStack(alignment:.leading,spacing:8) {
            Text(line.original).font(.title3)
            if chinese { Text(line.chinese).foregroundStyle(.secondary) }
            HStack {
                Button("正常朗读") { speech.speak(line.original,language:scene.language,rate:0.5) }
                Button("慢速朗读") { speech.speak(line.original,language:scene.language,rate:0.25) }
            }.buttonStyle(.bordered)
        }.frame(maxWidth:.infinity,alignment:.leading).padding()
        .background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius:16))
    }
}
