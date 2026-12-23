import AVFoundation
import SwiftUI

struct MainTabView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(LearningStore.self) private var learning
    var body: some View {
        TabView(selection: Binding(get: { learning.selectedTab }, set: { learning.selectedTab = $0 })) {
            HomeView().tabItem { Label("首页", systemImage: "house") }.tag(AppTab.home)
            LibraryView().tabItem { Label("词汇", systemImage: "books.vertical") }.tag(AppTab.library)
            DialogueView().tabItem { Label("对话", systemImage: "bubble.left.and.bubble.right") }.tag(AppTab.companion)
            NavigationStack { PracticeView() }
                .tabItem { Label("跟读", systemImage: "headphones") }.tag(AppTab.practice)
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
        .tint(scheme == .dark ? IslandTheme.mint : IslandTheme.green)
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
    @Environment(PurchaseManager.self) private var purchases
    @Environment(LearningStore.self) private var learning
    @Environment(\.colorScheme) private var scheme

    private var entries: [LearningEntry] {
        EditionContent.entries(hasLifetime: purchases.hasLifetimeAccess)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("香港粤语").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        Text("语言小岛").font(.largeTitle.bold())
                    }
                    IslandArt(name: "hk-harbour", height: 184)
                    VStack(alignment: .leading, spacing: 9) {
                        Text("今日学习").font(.headline)
                        Text("\(learning.todayCount) / \(learning.dailyGoal) 条").font(.subheadline.monospacedDigit())
                        ProgressView(value: Double(min(learning.todayCount, learning.dailyGoal)), total: Double(learning.dailyGoal))
                    }
                    .padding(16)
                    .background(IslandTheme.mint.opacity(scheme == .dark ? 0.19 : 0.85), in: RoundedRectangle(cornerRadius: 18))
                    if let previous = learning.progress.recentEntryIDs?.first,
                       let entry = entries.first(where: { $0.id == previous }) {
                        NavigationLink("继续学习 · \(entry.original)") { LearningEntryDetail(entry: entry) }
                            .buttonStyle(.borderedProminent)
                    }
                    recommendations
                    NavigationLink {
                        CourseView()
                    } label: {
                        HomeActionCard(title: "城市生活课程", subtitle: "从发音到日常对话", symbol: "book.closed")
                    }.buttonStyle(.plain)
                    HStack {
                        quickLink("词汇", "books.vertical", .library)
                        quickLink("对话", "bubble.left.and.bubble.right", .companion)
                        quickLink("跟读", "headphones", .practice)
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 12)
            }
            .background(scheme == .dark ? Color(uiColor: .systemBackground) : IslandTheme.cream)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var recommendations: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("今日推荐").font(.title3.bold())
            ForEach([LearningContentKind.word, .phrase], id: \.self) { kind in
                let choices = entries.filter { $0.kind == kind }
                let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
                if !choices.isEmpty {
                    let entry = choices[day % choices.count]
                    NavigationLink {
                        LearningEntryDetail(entry: entry)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.original).font(.headline)
                            Text(entry.pronunciation).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private func quickLink(_ title: String, _ icon: String, _ tab: AppTab) -> some View {
        Button { learning.selectedTab = tab } label: {
            Label(title, systemImage: icon).labelStyle(.titleAndIcon).frame(maxWidth: .infinity)
        }.buttonStyle(.bordered)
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
    @Environment(PurchaseManager.self) private var purchases
    @Environment(LearningStore.self) private var learning
    private var entries: [LearningEntry] {
        EditionContent.entries(hasLifetime: purchases.hasLifetimeAccess)
    }

    var body: some View {
        List {
            Section {
                IslandArt(name: "hk-course", height: 160).listRowInsets(EdgeInsets())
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
                NavigationLink("生活情景对话") { DialogueList() }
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
    @Environment(PurchaseManager.self) private var purchases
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
    @State private var loops = false
    @State private var slow = false
    @State private var selected: LearningEntry?
    private var current: LearningEntry? {
        if let choice = entry ?? selected { return choice }
        #if DEBUG
        return nil
        #else
        return EditionContent.entries(kind: .phrase, hasLifetime: purchases.hasLifetimeAccess).first
        #endif
    }

    private var hasPracticeText: Bool {
        #if DEBUG
        true
        #else
        current != nil
        #endif
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                IslandArt(name: "hk-speaking", height: 142)
                if entry == nil {
                    Picker("跟读句子", selection: $selected) {
                        Text("问候练习").tag(Optional<LearningEntry>.none)
                        ForEach(EditionContent.entries(kind: .phrase, hasLifetime: purchases.hasLifetimeAccess)) { phrase in
                            Text(phrase.original).tag(Optional(phrase))
                        }
                    }
                }
                if hasPracticeText {
                    Text(current?.original ?? sample).font(.title2.bold())
                    Text(current?.pronunciation ?? "nei5 hou2, gam1 jat6 gwo3 dak1 dim2 aa3?").font(.subheadline)
                } else {
                    Text("暂无已审校的跟读内容").font(.headline)
                }
                Text("粤拼尾数 1–6 标示声调。").font(.footnote).foregroundStyle(.secondary)
                Toggle("慢速播放", isOn: $slow)
                Toggle("单句循环", isOn: $loops)
                Button(speech.isSpeaking ? "停止播放" : "播放示范",
                       systemImage: speech.isSpeaking ? "stop.fill" : "speaker.wave.2") {
                    if speech.isSpeaking {
                        speech.stop()
                    } else {
                        recorder.stopPlayback()
                        speech.speak([current?.original ?? sample], language: practiceLanguage,
                                     rate: slow ? 0.3 : AVSpeechUtteranceDefaultSpeechRate, repeats: loops)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(recorder.isRecording || !hasPracticeText)
                Divider()
                Text("我的跟读").font(.headline)
                Button(recorder.isRecording ? "停止录音" : "开始录音",
                       systemImage: recorder.isRecording ? "stop.circle.fill" : "mic.circle.fill") {
                    if recorder.isRecording { recorder.stop() }
                    else { speech.stop(); recorder.start() }
                }.buttonStyle(.borderedProminent).disabled(!hasPracticeText)
                HStack {
                    Button("回放录音", systemImage: "play.circle") { speech.stop(); recorder.play() }
                    Button("删除录音", systemImage: "trash", role: .destructive) { recorder.delete() }
                }.buttonStyle(.bordered).disabled(!recorder.hasRecording || recorder.isRecording)
                Text(recorder.status).font(.footnote).foregroundStyle(.secondary)
                if !speech.status.isEmpty { Text(speech.status).font(.footnote).foregroundStyle(.secondary) }
                #if DEBUG
                NavigationLink("声调辨析 · 开发样本") { TonePracticeView() }
                #endif
                NavigationLink("到期复习") { ReviewSessionView(wrongOnly: false) }
                NavigationLink("错题复习") { ReviewSessionView(wrongOnly: true) }
            }.padding()
        }.navigationTitle("跟读")
        .onChange(of: selected) { stopPracticeAudio() }
        .onChange(of: loops) { speech.stop() }
        .onChange(of: slow) { speech.stop() }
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
    @Environment(PurchaseManager.self) private var purchases
    @State private var kind: LearningContentKind
    @State private var search = ""
    @State private var category = ""
    @State private var filter: Filter = .all
    @State private var level = ""
    @State private var highFrequencyOnly = false

    enum Filter: String, CaseIterable {
        case all = "全部"
        case favorite = "收藏"
        case history = "历史"
    }

    init(initialKind: LearningContentKind = .word) {
        _kind = State(initialValue: initialKind)
    }

    private var entries: [LearningEntry] {
        EditionContent.entries(kind: kind, hasLifetime: purchases.hasLifetimeAccess)
    }

    private var categories: [String] { Array(Set(entries.map(\.category))).sorted() }
    private var levels: [String] { Array(Set(entries.compactMap(\.level))).sorted() }

    private var filtered: [LearningEntry] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let indexed = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
        let candidates: [LearningEntry]
        switch filter {
        case .all: candidates = entries
        case .favorite: candidates = entries.filter { learning.progress.favoriteEntryIDs.contains($0.id) }
        case .history: candidates = (learning.progress.recentEntryIDs ?? []).compactMap { indexed[$0] }
        }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]
        let foldedQuery = query.folding(options: options, locale: nil)
        return candidates.filter { entry in
            (category.isEmpty || entry.category == category) &&
            (level.isEmpty || entry.level == level) &&
            (!highFrequencyOnly || entry.teaching?.frequency == "high") &&
            (query.isEmpty || [entry.original, entry.chinese, entry.pronunciation].contains {
                $0.folding(options: options, locale: nil).contains(foldedQuery)
            })
        }
    }

    var body: some View {
        NavigationStack {
            List {
                IslandArt(name: "hk-street", height: 122).listRowInsets(EdgeInsets())
                Section {
                    Picker("内容类型", selection: $kind) {
                        Text("词汇").tag(LearningContentKind.word)
                        Text("句子").tag(LearningContentKind.phrase)
                    }.pickerStyle(.segmented)
                    Picker("范围", selection: $filter) {
                        ForEach(Filter.allCases, id: \.self) { value in Text(value.rawValue).tag(value) }
                    }.pickerStyle(.segmented)
                    Picker("分类", selection: $category) {
                        Text("所有分类").tag("")
                        ForEach(categories, id: \.self) { value in Text(value).tag(value) }
                    }
                    if !levels.isEmpty {
                        Picker("难度", selection: $level) {
                            Text("所有难度").tag("")
                            ForEach(levels, id: \.self) { value in Text(value).tag(value) }
                        }
                    }
                    if entries.contains(where: { $0.teaching?.frequency == "high" }) {
                        Toggle("只看高频词", isOn: $highFrequencyOnly)
                    }
                }
                if filtered.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        IslandArt(name: "hk-study", height: 110)
                        Text("暂时没有匹配内容").font(.headline)
                        Button("清除筛选") { search = ""; category = ""; filter = .all; level = ""; highFrequencyOnly = false }
                    }
                } else {
                    ForEach(filtered) { entry in
                        NavigationLink {
                            LearningEntryDetail(entry: entry)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.original).font(.headline)
                                Text(entry.pronunciation).font(.subheadline).foregroundStyle(.secondary)
                                Text(entry.chinese).font(.caption)
                            }.padding(.vertical, 3)
                        }
                    }
                }
            }
            .navigationTitle("粤语词汇")
            .searchable(text: $search, prompt: "粤语、粤拼或普通话释义")
            .onChange(of: kind) { category = ""; level = ""; highFrequencyOnly = false }
        }
    }
}

struct LearningEntryDetail: View {
    let entry: LearningEntry
    @Environment(LearningStore.self) private var learning
    @State private var speech = SpeechService()
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                Text(entry.category.uppercased()).font(.caption.bold()).foregroundStyle(.secondary)
                Text(entry.original).font(.largeTitle.bold())
                Text(entry.pronunciation).font(.title3).foregroundStyle(.secondary)
                Text(entry.chinese).font(.title3)
                if let details = entry.teaching {
                    let tags = [details.partOfSpeech, details.region, details.register].compactMap { $0 }
                    if !tags.isEmpty {
                        Text(tags.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
                    }
                    if let example = details.example, let translation = details.exampleChinese {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("例句").font(.headline)
                            Text(example)
                            Text(translation).foregroundStyle(.secondary)
                            Button("朗读例句", systemImage: "speaker.wave.2") {
                                speech.speak(example, language: entry.language)
                            }
                        }
                    }
                    if let source = details.sourceID, let review = details.reviewReference {
                        Text("来源 \(source) · 审校 \(review)").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text("朗读使用设备上的粤语系统语音。").font(.caption).foregroundStyle(.secondary)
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
            }.padding()
        }.navigationTitle("学习内容").navigationBarTitleDisplayMode(.inline)
        .onAppear { learning.visit(entry.id) }
        .onDisappear { speech.stop() }
    }
}

struct DialogueView: View {
    var body: some View {
        NavigationStack {
            DialogueList()
        }
    }
}

struct DialogueList: View {
    private var scenes: [CompanionScene] {
        #if DEBUG
        CompanionScene.samples.filter { $0.language == .cantonese }
        #else
        []
        #endif
    }

    var body: some View {
        List(scenes) { scene in
            NavigationLink {
                IslandDialogueDetail(scene: scene)
            } label: {
                HStack(spacing: 12) {
                    IslandArt(name: scene.islandArtwork, height: 64).frame(width: 84)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(scene.title).font(.headline)
                        Text(scene.opening.original).font(.subheadline).foregroundStyle(.secondary)
                    }
                }.padding(.vertical, 5)
            }
        }
        .overlay {
            if scenes.isEmpty { ContentUnavailableView("暂无已审校对话", systemImage: "bubble.left.and.bubble.right") }
        }
        .navigationTitle("情景对话")
    }
}

private extension CompanionScene {
    var islandArtwork: String {
        switch id {
        case "yue-food": "hk-cafe"
        case "yue-shop": "hk-market"
        case "yue-transit": "hk-transit"
        default: "hk-chat"
        }
    }
}

struct IslandDialogueDetail: View {
    let scene: CompanionScene
    @State private var speech = SpeechService()
    @State private var branch = 0
    @State private var showsTranslation = true

    private var lines: [CompanionLine] {
        let selection = scene.branches[branch]
        return [scene.opening, selection.answer, selection.reply]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                IslandArt(name: scene.islandArtwork, height: 164)
                Picker("练习版本", selection: $branch) {
                    ForEach(scene.branches.indices, id: \.self) { index in
                        Text("版本 \(index + 1)").tag(index)
                    }
                }.pickerStyle(.segmented)
                Toggle("显示普通话翻译", isOn: $showsTranslation)
                HStack {
                    Button(speech.isSpeaking ? "停止播放" : "轮流播放整段",
                           systemImage: speech.isSpeaking ? "stop.fill" : "speaker.wave.2") {
                        if speech.isSpeaking { speech.stop() }
                        else { speech.speak(lines.map(\.original), language: .cantonese) }
                    }.buttonStyle(.borderedProminent)
                }
                ForEach(lines.indices, id: \.self) { index in
                    let line = lines[index]
                    VStack(alignment: .leading, spacing: 7) {
                        Text(index == 1 ? "角色 B" : "角色 A")
                            .font(.caption.bold()).foregroundStyle(.secondary)
                        Text(line.original).font(.title3.bold())
                        if showsTranslation { Text(line.chinese).foregroundStyle(.secondary) }
                        HStack {
                            Button("重播") { speech.speak(line.original, language: .cantonese) }
                            NavigationLink("跟读") {
                                PracticeView(entry: LearningEntry(
                                    id: "\(scene.id)-\(branch)-\(index)", language: .cantonese,
                                    kind: .dialogue, category: scene.title, original: line.original,
                                    pronunciation: "这句的粤拼待审校", chinese: line.chinese, isFreeSample: true
                                ))
                            }
                        }.buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
                }
                if !speech.status.isEmpty { Text(speech.status).font(.footnote).foregroundStyle(.secondary) }
            }.padding()
        }
        .navigationTitle(scene.title)
        .onChange(of: branch) { speech.stop() }
        .onDisappear { speech.stop() }
    }
}

struct ProfileView: View {
    @Environment(LearningStore.self) private var learning
    @Environment(PurchaseManager.self) private var purchases
    var body: some View {
        NavigationStack {
            List {
                Section("学习记录") {
                    LabeledContent("今日已学", value: "\(learning.todayCount) 条")
                    Picker("每日目标", selection: Binding(
                        get: { learning.dailyGoal }, set: { learning.dailyGoal = $0 }
                    )) {
                        ForEach([3, 5, 10, 15], id: \.self) { goal in
                            Text("\(goal) 条").tag(goal)
                        }
                    }
                    NavigationLink("收藏词汇") { SavedLearningEntries() }
                    NavigationLink("每日学习记录") {
                        List {
                            let days = learning.progress.dailyStudy ?? [:]
                            ForEach(days.keys.sorted(by: >), id: \.self) { date in
                                LabeledContent(date.formatted(date: .abbreviated, time: .omitted),
                                               value: "\(days[date]?.count ?? 0) 条")
                            }
                            if days.isEmpty { Text("开始学习后在这里查看记录。") }
                        }.navigationTitle("每日学习记录")
                    }
                    NavigationLink("错题复习") { ReviewSessionView(wrongOnly: true) }
                }
                Section("终身完整版") {
                    if purchases.hasLifetimeAccess {
                        Label("终身权益已恢复", systemImage: "checkmark.seal.fill")
                    } else if EditionContent.hasApprovedPaidEntries {
                        NavigationLink("解锁终身完整版") { LifetimePaywall() }
                    } else {
                        Text("完整版内容正在审校，暂未开放购买。")
                    }
                    Button("恢复购买") { Task { await purchases.restorePurchases() } }
                        .disabled(purchases.isRestoring)
                    if let message = purchases.purchaseMessage {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section("关于") {
                    NavigationLink("数据来源与版权") { ContentCreditsView() }
                    NavigationLink("隐私") {
                        List {
                            Text("学习记录、收藏和跟读录音保存在设备上。")
                            Text("录音时才请求麦克风权限。App 不上传跟读录音。")
                            Text("购买和恢复由 App Store 处理。")
                        }.navigationTitle("隐私")
                    }
                    NavigationLink("关于语言小岛") {
                        List {
                            Text("语言小岛 · 粤语学习版")
                            Text("香港粤语 · 离线学习")
                        }.navigationTitle("关于语言小岛")
                    }
                }
            }.navigationTitle("我的")
        }
    }
}


private struct SavedLearningEntries: View {
    @Environment(LearningStore.self) private var learning
    @Environment(PurchaseManager.self) private var purchases
    private var items: [LearningEntry] {
        EditionContent.entries(hasLifetime: purchases.hasLifetimeAccess)
            .filter { learning.progress.favoriteEntryIDs.contains($0.id) }
    }

    var body: some View {
        List(items) { entry in
            NavigationLink(entry.original) { LearningEntryDetail(entry: entry) }
        }
        .overlay {
            if items.isEmpty { ContentUnavailableView("还没有收藏词汇", systemImage: "star") }
        }
        .navigationTitle("收藏词汇")
    }
}


struct ReviewSessionView: View {
    @Environment(PurchaseManager.self) private var purchases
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
                IslandArt(name: "hk-study", height: 135)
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
                entries = learning.reviewQueue(at: Date(), wrongOnly: wrongOnly, hasLifetime: purchases.hasLifetimeAccess)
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
