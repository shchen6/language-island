import SwiftUI

struct MainTabView: View {
    @Environment(LearningStore.self) private var learning
    var body: some View {
        TabView(selection: Binding(get: { learning.selectedTab }, set: { learning.selectedTab = $0 })) {
            HomeView().tabItem { Label("首页", systemImage: "house") }.tag(AppTab.home)
            CourseView().tabItem { Label("课程", systemImage: "book.closed") }.tag(AppTab.courses)
            PracticeView().tabItem { Label("练习", systemImage: "headphones") }.tag(AppTab.practice)
            LibraryView().tabItem { Label("词库", systemImage: "books.vertical") }.tag(AppTab.library)
            ProfileView().tabItem { Label("我的", systemImage: "person.crop.circle") }.tag(AppTab.mine)
        }
        .tint(Color(red: 0.13, green: 0.48, blue: 0.34))
    }
}

struct LanguagePicker: View {
    @Environment(LearningStore.self) private var learning
    var body: some View {
        HStack(spacing: 8) {
            ForEach(LearningLanguage.allCases) { language in
                Button(language.displayName) { learning.switchLanguage(to: language) }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(learning.language == language ? Color.green.opacity(0.16) : Color(.secondarySystemBackground))
                    .foregroundStyle(learning.language == language ? Color.green : Color.primary)
                    .clipShape(Capsule()).buttonStyle(.plain)
            }
        }
    }
}

struct HomeView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("LANGUAGE ISLAND").font(.caption.weight(.bold)).tracking(2).foregroundStyle(.secondary)
                        Text("语言小岛").font(.largeTitle.bold())
                        Text("每天一点点，开口自然说。").foregroundStyle(.secondary)
                    }
                    LanguagePicker()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("今天想学什么？").font(.title3.bold())
                        NavigationLink { LibraryView() } label: { HomeActionCard(title: "词汇与完整句子", subtitle: "按主题学习，随时听发音", symbol: "character.book.closed") }
                        NavigationLink { CompanionGallery() } label: { HomeActionCard(title: "角色口语陪练", subtitle: "选择伙伴，离线互动", symbol: "person.2") }
                        NavigationLink { DialogueView() } label: { HomeActionCard(title: "生活情景对话", subtitle: "学习真实日常交流", symbol: "bubble.left.and.bubble.right") }
                        NavigationLink { PracticeView() } label: { HomeActionCard(title: "听读跟练", subtitle: "听一句、读一句、录音回放", symbol: "headphones") }
                    }
                    Text("粤语主修 · 日语 · 韩语").font(.footnote).foregroundStyle(.secondary)
                }.padding()
            }.navigationBarHidden(true)
        }
    }
}

struct HomeActionCard: View {
    let title: String
    let subtitle: String
    let symbol: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.title2).foregroundStyle(.green).frame(width: 48, height: 48).background(Color.green.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }.padding().background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct CourseView: View {
    @Environment(LearningStore.self) private var learning
    var body: some View {
        NavigationStack {
            List {
                Section {
                    LanguagePicker().listRowInsets(EdgeInsets())
                }
                Section("从这里开始") {
                    NavigationLink {
                        PracticeView()
                    } label: {
                        Label("\(learning.language.displayName)发音与听读",systemImage:"waveform")
                    }
                    NavigationLink {
                        LibraryView()
                    } label: {
                        Label("常用词汇",systemImage:"character.book.closed")
                    }
                    NavigationLink {
                        LibraryView(initialKind:.phrase)
                    } label: {
                        Label("日常完整句子",systemImage:"text.quote")
                    }
                    NavigationLink {
                        DialogueView()
                    } label: {
                        Label("生活情景对话",systemImage:"bubble.left.and.bubble.right")
                    }
                    NavigationLink {
                        CompanionGallery()
                    } label: {
                        Label("选择口语陪练伙伴",systemImage:"person.2")
                    }
                }
                Section("学习说明") {
                    Label("每条内容提供原文、中文和发音提示",systemImage:"text.book.closed")
                    Label("可正常播放，也可慢速跟读",systemImage:"tortoise")
                    Label("收藏和学习记录保存在本机",systemImage:"iphone")
                }
            }.navigationTitle("课程")
        }
    }
}

struct PracticeView: View {
    @Environment(LearningStore.self) private var learning
    @State private var speech = SpeechService()
    @State private var recorder = PracticeRecorder()
    private var sample: String {
        switch learning.language {
        case .cantonese: "你好，今日過得點呀？"
        case .japanese: "こんにちは。今日はどうですか？"
        case .korean: "안녕하세요. 오늘은 어때요?"
        }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing:20) {
                LanguagePicker()
                Text("听读跟练").font(.largeTitle.bold())
                Text(sample).font(.title2.weight(.semibold)).multilineTextAlignment(.center)
                Text("先听标准发音，再录下自己的朗读").foregroundStyle(.secondary)
                HStack {
                    Button { speech.speak(sample,language:learning.language,rate:AVSpeechUtteranceDefaultSpeechRate) } label: {
                        Label("正常播放",systemImage:"speaker.wave.2.fill")
                    }.buttonStyle(.borderedProminent)
                    Button { speech.speak(sample,language:learning.language,rate:AVSpeechUtteranceMinimumSpeechRate) } label: {
                        Label("慢速播放",systemImage:"tortoise")
                    }.buttonStyle(.bordered)
                }
                Divider()
                Text("我的跟读").font(.headline)
                if recorder.isRecording {
                    Button { recorder.stop() } label: { Label("停止录音",systemImage:"stop.circle.fill") }
                        .buttonStyle(.borderedProminent).tint(.red)
                } else {
                    Button { recorder.start() } label: { Label("开始录音",systemImage:"mic.circle.fill") }
                        .buttonStyle(.borderedProminent)
                }
                HStack {
                    Button { recorder.play() } label: { Label("回放录音",systemImage:"play.circle") }
                        .disabled(!recorder.hasRecording || recorder.isRecording)
                    Button(role:.destructive) { recorder.delete() } label: { Label("删除录音",systemImage:"trash") }
                        .disabled(!recorder.hasRecording)
                }.buttonStyle(.bordered)
                Text(recorder.status).font(.footnote).foregroundStyle(.secondary)
                if !speech.status.isEmpty { Text(speech.status).font(.footnote).foregroundStyle(.orange).multilineTextAlignment(.center) }
                Text("录音只保存在本机，不会上传。").font(.caption).foregroundStyle(.secondary)
                Spacer()
            }.padding().navigationTitle("练习")
        }.onDisappear { speech.stop(); if recorder.isRecording { recorder.stop() } }
    }
}

struct LibraryView: View {
    @Environment(LearningStore.self) private var learning
    @State private var kind: LearningContentKind
    init(initialKind: LearningContentKind = .word) { _kind = State(initialValue: initialKind) }
    @State private var search = ""
    @State private var speech = SpeechService()

    private var filtered: [LearningEntry] {
        StarterContent.entries(language: learning.language, kind: kind).filter {
            search.isEmpty || $0.original.localizedCaseInsensitiveContains(search) || $0.chinese.localizedCaseInsensitiveContains(search)
        }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing:12) {
                LanguagePicker().padding(.horizontal)
                Picker("内容类型", selection:$kind) {
                    Text("词汇").tag(LearningContentKind.word)
                    Text("句子").tag(LearningContentKind.phrase)
                }.pickerStyle(.segmented).padding(.horizontal)
                TextField("搜索原文或中文",text:$search).textFieldStyle(.roundedBorder).padding(.horizontal)
                if filtered.isEmpty {
                    ContentUnavailableView("暂时没有匹配内容",systemImage:"magnifyingglass")
                } else {
                    List(filtered) { entry in
                        NavigationLink {
                            LearningEntryDetail(entry:entry)
                        } label: {
                            VStack(alignment:.leading,spacing:5) {
                                Text(entry.original).font(.headline)
                                Text(entry.chinese).font(.subheadline).foregroundStyle(.secondary)
                                Text(entry.pronunciation).font(.caption).foregroundStyle(.secondary)
                            }.padding(.vertical,4)
                        }
                    }.listStyle(.plain)
                }
            }.navigationTitle("词汇与句子")
        }.onDisappear { speech.stop() }
    }
}

struct LearningEntryDetail: View {
    let entry: LearningEntry
    @Environment(LearningStore.self) private var learning
    @State private var speech = SpeechService()
    var body: some View {
        VStack(alignment:.leading,spacing:18) {
            Text(entry.category.uppercased()).font(.caption.bold()).foregroundStyle(.secondary)
            Text(entry.original).font(.largeTitle.bold())
            Text(entry.pronunciation).font(.title3).foregroundStyle(.secondary)
            Text(entry.chinese).font(.title3)
            HStack {
                Button { speech.speak(entry.original,language:entry.language,rate:AVSpeechUtteranceDefaultSpeechRate) } label: { Label("正常朗读",systemImage:"speaker.wave.2") }
                Button { speech.speak(entry.original,language:entry.language,rate:AVSpeechUtteranceMinimumSpeechRate) } label: { Label("慢速朗读",systemImage:"tortoise") }
            }.buttonStyle(.borderedProminent)
            Button {
                learning.toggleFavorite(entry.id)
            } label: {
                Label(learning.progress.favoriteEntryIDs.contains(entry.id) ? "取消收藏" : "收藏",systemImage:"star")
            }.buttonStyle(.bordered)
            Button("标记已学习") { learning.markLearned(entry.id) }.buttonStyle(.bordered)
            Spacer()
        }.padding().navigationTitle("学习内容").navigationBarTitleDisplayMode(.inline)
        .onDisappear { speech.stop() }
    }
}

struct DialogueView: View {
    @Environment(LearningStore.self) private var learning
    var body: some View {
        NavigationStack {
            VStack(spacing:12) {
                LanguagePicker().padding(.horizontal)
                List(CompanionScene.samples.filter{$0.language == learning.language}) { scene in
                    NavigationLink {
                        CompanionChat(person: Companion.all.first{$0.language == learning.language}!,scene:scene)
                    } label: {
                        VStack(alignment:.leading,spacing:5) {
                            Text(scene.title).font(.headline)
                            Text(scene.opening.original).foregroundStyle(.secondary)
                            Text(scene.opening.chinese).font(.caption).foregroundStyle(.secondary)
                        }.padding(.vertical,4)
                    }
                }.listStyle(.plain)
            }.navigationTitle("情景对话")
        }
    }
}

struct ProfileView: View {
    @Environment(PurchaseManager.self) private var purchases
    var body: some View {
        NavigationStack {
            List {
                Section("完整版") {
                    if purchases.hasLifetimeAccess { Label("终身完整版已解锁", systemImage: "checkmark.seal.fill") }
                    else { NavigationLink("解锁终身完整版") { LifetimePaywall() } }
                    Button("恢复购买") { Task { await purchases.restorePurchases() } }
                }
                Section("设置") {
                    Label("离线优先", systemImage: "wifi.slash")
                    Label("无需注册账号", systemImage: "person.crop.circle.badge.checkmark")
                }
            }.navigationTitle("我的")
        }
    }
}
