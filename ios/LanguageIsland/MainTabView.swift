import AVFoundation
import SwiftUI

struct MainTabView: View {
    @Environment(LearningStore.self) private var learning
    var body: some View {
        TabView(selection: Binding(get: { learning.selectedTab }, set: { learning.selectedTab = $0 })) {
            HomeView().tabItem { Label("首页", systemImage: "house") }.tag(AppTab.home)
            LibraryView().tabItem { Label("词库", systemImage: "books.vertical") }.tag(AppTab.library)
            PracticeView().tabItem { Label("练习", systemImage: "headphones") }.tag(AppTab.practice)
            NavigationStack { CompanionGallery() }
                .tabItem { Label("角色陪练", systemImage: "person.2") }.tag(AppTab.companion)
            ProfileView().tabItem { Label("我的", systemImage: "person.crop.circle") }.tag(AppTab.mine)
        }
        #if DEBUG
        .safeAreaInset(edge: .top, spacing: 0) {
            Text("开发预览 · 教学内容待审校")
                .font(.caption)
                .padding(6)
                .frame(maxWidth: .infinity)
                .background(.thinMaterial)
        }
        #endif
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
                        Text("语言小岛").font(.largeTitle.bold())
                        Text("每天一点点，开口自然说。").foregroundStyle(.secondary)
                    }
                    LanguagePicker()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("今天想学什么？").font(.title3.bold())
                        NavigationLink { CourseView() } label: { HomeActionCard(title: "零基础路线", subtitle: "从发音、词句到情景对话", symbol: "book.closed") }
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
    private var entries: [LearningEntry] {
        StarterContent.entries(language: learning.language)
    }

    var body: some View {
        List {
            Section {
                LanguagePicker().listRowInsets(EdgeInsets())
            }
            Section("第一级 · 发音与词汇") {
                NavigationLink {
                    PracticeView()
                } label: {
                    Label("\(learning.language.displayName)发音与听读", systemImage: "waveform")
                }
                courseEntries(kind: .word)
            }
            Section("第二级 · 常用句子") {
                courseEntries(kind: .phrase)
            }
            Section("第三级 · 生活情景") {
                NavigationLink("生活情景对话") { DialogueView() }
                NavigationLink("选择口语陪练伙伴") { CompanionGallery() }
            }
            Section("学习说明") {
                Label("每条内容提供原文、中文和发音提示",systemImage:"text.book.closed")
                Label("可正常播放，也可慢速跟读",systemImage:"tortoise")
                Label("收藏和学习记录保存在本机",systemImage:"iphone")
            }
        }.navigationTitle("课程")
    }

    private func courseEntries(kind: LearningContentKind) -> some View {
        let items = entries.filter { $0.kind == kind }
        let completed = items.filter { learning.progress.learnedEntryIDs.contains($0.id) }.count
        return Group {
            if !items.isEmpty {
                ProgressView(value: Double(completed), total: Double(items.count)) {
                    Text("已学习 \(completed)/\(items.count)")
                }
            }
            ForEach(items) { entry in
                NavigationLink(entry.original) { LearningEntryDetail(entry: entry) }
            }
        }
    }
}

struct PracticeView: View {
    @Environment(LearningStore.self) private var learning
    @State private var speech = SpeechService()
    @State private var recorder = PracticeRecorder()
    let entry: LearningEntry?

    init(entry: LearningEntry? = nil) {
        self.entry = entry
    }

    private var practiceLanguage: LearningLanguage { entry?.language ?? learning.language }

    private var sample: String {
        if let entry { return entry.original }
        return switch practiceLanguage {
        case .cantonese: "你好，今日過得點呀？"
        case .japanese: "こんにちは。今日はどうですか？"
        case .korean: "안녕하세요. 오늘은 어때요?"
        }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing:20) {
                if entry == nil {
                    LanguagePicker()
                }
                Text("听读跟练").font(.largeTitle.bold())
                Text(sample).font(.title2.weight(.semibold)).multilineTextAlignment(.center)
                Text("先听标准发音，再录下自己的朗读").foregroundStyle(.secondary)
                HStack {
                    Button { recorder.stopPlayback(); speech.speak(sample,language:practiceLanguage,rate:AVSpeechUtteranceDefaultSpeechRate) } label: {
                        Label("正常播放",systemImage:"speaker.wave.2.fill")
                    }.buttonStyle(.borderedProminent)
                    Button { recorder.stopPlayback(); speech.speak(sample,language:practiceLanguage,rate:AVSpeechUtteranceMinimumSpeechRate) } label: {
                        Label("慢速播放",systemImage:"tortoise")
                    }.buttonStyle(.bordered)
                }.disabled(recorder.isRecording)
                NavigationLink("到期复习") { ReviewSessionView(wrongOnly: false) }
                NavigationLink("错题复习") { ReviewSessionView(wrongOnly: true) }
                Divider()
                Text("我的跟读").font(.headline)
                if recorder.isRecording {
                    Button { recorder.stop() } label: { Label("停止录音",systemImage:"stop.circle.fill") }
                        .buttonStyle(.borderedProminent).tint(.red)
                } else {
                    Button { speech.stop(); recorder.start() } label: { Label("开始录音",systemImage:"mic.circle.fill") }
                        .buttonStyle(.borderedProminent)
                }
                HStack {
                    Button { speech.stop(); recorder.play() } label: { Label("回放录音",systemImage:"play.circle") }
                        .disabled(!recorder.hasRecording || recorder.isRecording)
                    Button(role:.destructive) { recorder.delete() } label: { Label("删除录音",systemImage:"trash") }
                        .disabled(!recorder.hasRecording)
                }.buttonStyle(.bordered)
                Text(recorder.status).font(.footnote).foregroundStyle(.secondary)
                if !speech.status.isEmpty { Text(speech.status).font(.footnote).foregroundStyle(.orange).multilineTextAlignment(.center) }
                Text("录音只保存在本机，不会上传。").font(.caption).foregroundStyle(.secondary)
                Spacer()
            }.padding().navigationTitle("练习")
        }
        .onChange(of: learning.language) { stopPracticeAudio() }
        .onDisappear { stopPracticeAudio() }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { notification in
            guard let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  type == AVAudioSession.InterruptionType.began.rawValue else { return }
            stopPracticeAudio()
        }
    }

    private func stopPracticeAudio() {
        speech.stop()
        recorder.stop()
        recorder.stopPlayback()
    }
}

struct LibraryView: View {
    @Environment(LearningStore.self) private var learning
    @State private var kind: LearningContentKind
    init(initialKind: LearningContentKind = .word) { _kind = State(initialValue: initialKind) }
    @State private var search = ""

    private var filtered: [LearningEntry] {
        StarterContent.entries(language: learning.language, kind: kind).filter {
            let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
            return query.isEmpty || [$0.original, $0.chinese, $0.pronunciation].contains {
                $0.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
                    .contains(query.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil))
            }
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
                #if DEBUG
                NavigationLink("大词典开发预览") { DraftDictionaryView(language: learning.language) }
                #endif
                TextField("搜索原文、中文或读音",text:$search).textFieldStyle(.roundedBorder).padding(.horizontal)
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
        }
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
            if learning.progress.reviewCards?[entry.id] == nil {
                Button("加入复习") { learning.addToReview(entry.id) }.buttonStyle(.bordered)
            } else {
                Label("已加入复习", systemImage: "calendar.badge.checkmark")
            }
            if !speech.status.isEmpty {
                Text(speech.status).font(.footnote).foregroundStyle(.secondary)
            }
            NavigationLink("跟读这条内容") { PracticeView(entry: entry) }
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
                    NavigationLink("数据来源与版权") { ContentCreditsView() }
                    Label("离线优先", systemImage: "wifi.slash")
                    Label("无需注册账号", systemImage: "person.crop.circle.badge.checkmark")
                }
            }.navigationTitle("我的")
        }
    }
}


struct ReviewSessionView: View {
    @Environment(LearningStore.self) private var learning
    let wrongOnly: Bool
    @State private var entries: [LearningEntry] = []
    @State private var index = 0
    @State private var revealed = false
    @State private var speech = SpeechService()

    var body: some View {
        List {
            if entries.indices.contains(index) {
                let entry = entries[index]
                Section {
                    Text(entry.original).font(.title2)
                    if revealed {
                        Text(entry.pronunciation).foregroundStyle(.secondary)
                        Text(entry.chinese)
                        Button("听读音") { speech.speak(entry.original, language: entry.language) }
                        NavigationLink("跟读并录音") { PracticeView(entry: entry) }
                        if !speech.status.isEmpty {
                            Text(speech.status).font(.footnote)
                        }
                        Button("想起来了") { answer(entry, correct: true) }
                        Button("还需要练习") { answer(entry, correct: false) }
                    } else {
                        Button("显示读音和释义") { revealed = true }
                    }
                } header: {
                    Text("第 \(index + 1) / \(entries.count) 张")
                }
            } else {
                ContentUnavailableView(
                    index == 0 ? "当前没有待复习词句" : "本轮复习已完成",
                    systemImage: "checkmark.circle",
                    description: Text("可以在词条详情中加入复习。")
                )
            }
            Section("复习间隔") {
                Text("连续答对后，复习间隔依次为 1、3、7、14、30 天。忘记时从头计时，10 分钟后可以再次复习。")
            }
        }
        .navigationTitle(wrongOnly ? "错题复习" : "到期复习")
        .onDisappear { speech.stop() }
        .onAppear {
            if index == 0 && entries.isEmpty {
                entries = learning.reviewQueue(at: Date(), wrongOnly: wrongOnly)
            }
        }
    }

    private func answer(_ entry: LearningEntry, correct: Bool) {
        speech.stop()
        learning.recordReview(entry.id, correct: correct)
        revealed = false
        index += 1
    }
}
