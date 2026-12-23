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
        .init(id:"yue-chat",language:.cantonese,title:"朋友闲聊",opening:.init(original:"喂，你今日过得点呀？",chinese:"嗨，你今天过得怎么样？"),branches:[
            .init(id:0,answer:.init(original:"几好呀，啱啱收工。",chinese:"挺好的，刚下班。"),reply:.init(original:"咁今晚一齐食饭呀？",chinese:"那今晚一起吃饭吗？")),
            .init(id:1,answer:.init(original:"有啲攰，今日好多嘢做。",chinese:"有点累，今天事情很多。"),reply:.init(original:"辛苦晒，返去休息下啦。",chinese:"辛苦了，回去休息一下吧。"))]),
        .init(id:"yue-coffee",language:.cantonese,title:"约朋友饮咖啡",opening:.init(original:"听日得唔得闲呀？",chinese:"明天有空吗？"),branches:[
            .init(id:0,answer:.init(original:"得呀，几时见？",chinese:"有空，几点见？"),reply:.init(original:"下午三点，喺地铁站等。",chinese:"下午三点，在地铁站等。")),
            .init(id:1,answer:.init(original:"听日唔得闲，后日可以吗？",chinese:"明天没空，后天可以吗？"),reply:.init(original:"冇问题，到时再联络。",chinese:"没问题，到时再联系。"))]),
        .init(id:"yue-food",language:.cantonese,title:"餐厅点餐",opening:.init(original:"唔该，两位，有冇位呀？",chinese:"你好，两位，有座位吗？"),branches:[
            .init(id:0,answer:.init(original:"有呀，呢边请坐。",chinese:"有的，请坐这边。"),reply:.init(original:"唔该，想睇下餐牌。",chinese:"谢谢，我想看一下菜单。")),
            .init(id:1,answer:.init(original:"而家要等十分钟。",chinese:"现在需要等十分钟。"),reply:.init(original:"好呀，我哋等阵。",chinese:"好的，我们等一会儿。"))]),
        .init(id:"yue-shop",language:.cantonese,title:"买衫购物",opening:.init(original:"唔该，有冇大一个码呀？",chinese:"请问有大一码的吗？"),branches:[
            .init(id:0,answer:.init(original:"有呀，我帮你拎。",chinese:"有的，我帮你拿。"),reply:.init(original:"唔该，我想试身。",chinese:"谢谢，我想试穿。")),
            .init(id:1,answer:.init(original:"唔好意思，呢款冇货喇。",chinese:"不好意思，这款没货了。"),reply:.init(original:"咁有冇差唔多款式？",chinese:"那有没有类似款式？"))]),
        .init(id:"yue-work",language:.cantonese,title:"工作沟通",opening:.init(original:"份文件你睇咗未呀？",chinese:"那份文件你看了吗？"),branches:[
            .init(id:0,answer:.init(original:"睇咗，有两个地方想确认。",chinese:"看了，有两个地方想确认。"),reply:.init(original:"好呀，你标出来发俾我。",chinese:"好的，你标出来发给我。")),
            .init(id:1,answer:.init(original:"未呀，我下晝睇。",chinese:"还没，我下午看。"),reply:.init(original:"唔紧要，聽日之前覆我就得。",chinese:"没关系，明天之前回复我就行。"))]),
        .init(id:"yue-help",language:.cantonese,title:"听不明白时",opening:.init(original:"唔好意思，你可唔可以讲多次？",chinese:"不好意思，可以再说一次吗？"),branches:[
            .init(id:0,answer:.init(original:"当然可以，我讲慢啲。",chinese:"当然可以，我说慢一点。"),reply:.init(original:"唔该晒，而家清楚喇。",chinese:"非常感谢，现在清楚了。")),
            .init(id:1,answer:.init(original:"我打几个字俾你睇。",chinese:"我打几个字给你看。"),reply:.init(original:"好呀，咁就最清楚。",chinese:"好啊，这样最清楚。"))]),

        .init(id:"yue-transit",language:.cantonese,title:"交通問路",opening:.init(original:"唔該，去渡輪碼頭要行幾耐呀？",chinese:"请问，走到渡轮码头要多久？"),branches:[
            .init(id:0,answer:.init(original:"沿住海旁行，五分鐘左右。",chinese:"沿着海边走，五分钟左右。"),reply:.init(original:"好，我沿住海旁行，唔該晒。",chinese:"好，我沿着海边走，谢谢。")),
            .init(id:1,answer:.init(original:"你要過對面馬路，跟住轉左。",chinese:"你要先过马路，然后左转。"),reply:.init(original:"過馬路再轉左，明白喇。",chinese:"过马路再左转，明白了。"))]),

        .init(id:"yue-family",language:.cantonese,title:"家庭交流",opening:.init(original:"今晚返唔返屋企食飯呀？",chinese:"今晚回家吃饭吗？"),branches:[
            .init(id:0,answer:.init(original:"返呀，不過會夜少少。",chinese:"回呀，不过会晚一点。"),reply:.init(original:"好，我留啲餸畀你。",chinese:"好，我给你留点菜。")),
            .init(id:1,answer:.init(original:"今晚唔返喇，你哋食先啦。",chinese:"今晚不回了，你们先吃吧。"),reply:.init(original:"收到，返嚟嗰陣小心啲。",chinese:"知道了，回来时小心一点。"))]),
        .init(id:"yue-clinic",language:.cantonese,title:"診所就診",opening:.init(original:"你好，我約咗三點睇醫生。",chinese:"你好，我预约了三点看医生。"),branches:[
            .init(id:0,answer:.init(original:"你好，請問你點稱呼？",chinese:"你好，请问怎么称呼？"),reply:.init(original:"我姓陳，唔該。",chinese:"我姓陈，谢谢。")),
            .init(id:1,answer:.init(original:"好，請坐低等一陣。",chinese:"好，请坐下等一会儿。"),reply:.init(original:"唔該，係咪喺呢度等呀？",chinese:"谢谢，是在这里等吗？"))]),
        .init(id:"yue-hotel",language:.cantonese,title:"旅遊住宿",opening:.init(original:"你好，我訂咗房，想辦入住。",chinese:"你好，我订了房，想办理入住。"),branches:[
            .init(id:0,answer:.init(original:"好，請問訂房用咗咩名？",chinese:"好的，请问是用什么名字预订的？"),reply:.init(original:"用陳小姐個名訂嘅。",chinese:"用的是陈小姐的名字。")),
            .init(id:1,answer:.init(original:"間房未執好，可以先放低行李。",chinese:"房间还没收拾好，可以先寄存行李。"),reply:.init(original:"好呀，行李可以擺喺邊度？",chinese:"好啊，行李可以放在哪里？"))]),

        .init(id:"ja-chat",language:.japanese,title:"朋友闲聊",opening:.init(original:"今日はどうだった？",chinese:"今天过得怎么样？"),branches:[
            .init(id:0,answer:.init(original:"忙しかったけど、楽しかったよ。",chinese:"虽然很忙，但很开心。"),reply:.init(original:"それはよかったね。",chinese:"那真是太好了。")),
            .init(id:1,answer:.init(original:"ちょっと疲れた。",chinese:"有点累。"),reply:.init(original:"無理しないで、ゆっくり休んでね。",chinese:"别勉强自己，好好休息。"))]),
        .init(id:"ja-plan",language:.japanese,title:"约时间",opening:.init(original:"明日、時間ある？",chinese:"明天有空吗？"),branches:[
            .init(id:0,answer:.init(original:"午後なら大丈夫だよ。",chinese:"下午的话可以。"),reply:.init(original:"じゃあ、三時に会おう。",chinese:"那我们三点见。")),
            .init(id:1,answer:.init(original:"ごめん、明日はちょっと忙しい。",chinese:"抱歉，明天有点忙。"),reply:.init(original:"わかった。また今度にしよう。",chinese:"知道了，下次再约吧。"))]),
        .init(id:"ja-food",language:.japanese,title:"餐厅点餐",opening:.init(original:"二人ですが、席はありますか。",chinese:"两位，请问有座位吗？"),branches:[
            .init(id:0,answer:.init(original:"はい、窓側のお席へどうぞ。",chinese:"有的，请坐靠窗的位置。"),reply:.init(original:"ありがとうございます。メニューをお願いします。",chinese:"谢谢，请给我菜单。")),
            .init(id:1,answer:.init(original:"申し訳ありません。少々お待ちください。",chinese:"不好意思，请稍等。"),reply:.init(original:"はい、大丈夫です。",chinese:"好的，没关系。"))]),
        .init(id:"ja-shop",language:.japanese,title:"购物试穿",opening:.init(original:"この服の大きいサイズはありますか。",chinese:"这件衣服有大一码吗？"),branches:[
            .init(id:0,answer:.init(original:"はい、こちらをお試しください。",chinese:"有的，请试试这一件。"),reply:.init(original:"試着室はどこですか。",chinese:"试衣间在哪里？")),
            .init(id:1,answer:.init(original:"申し訳ありません。在庫がありません。",chinese:"不好意思，没有库存了。"),reply:.init(original:"似たデザインはありますか。",chinese:"有类似的款式吗？"))]),
        .init(id:"ja-work",language:.japanese,title:"工作沟通",opening:.init(original:"資料を確認しましたか。",chinese:"你看过资料了吗？"),branches:[
            .init(id:0,answer:.init(original:"はい、二つ確認したい点があります。",chinese:"看过了，有两点想确认。"),reply:.init(original:"メールで送ってください。",chinese:"请用邮件发给我。")),
            .init(id:1,answer:.init(original:"まだです。午後に確認します。",chinese:"还没，下午确认。"),reply:.init(original:"わかりました。よろしくお願いします。",chinese:"知道了，麻烦你了。"))]),
        .init(id:"ja-help",language:.japanese,title:"请对方说慢一点",opening:.init(original:"すみません、もう一度お願いします。",chinese:"不好意思，请再说一遍。"),branches:[
            .init(id:0,answer:.init(original:"もちろんです。ゆっくり話しますね。",chinese:"当然，我慢慢说。"),reply:.init(original:"ありがとうございます。よく分かりました。",chinese:"谢谢，我听明白了。")),
            .init(id:1,answer:.init(original:"紙に書きましょうか。",chinese:"要不要写在纸上？"),reply:.init(original:"はい、お願いします。",chinese:"好的，麻烦你了。"))]),

        .init(id:"ko-chat",language:.korean,title:"朋友闲聊",opening:.init(original:"오늘 하루 어땠어요?",chinese:"今天过得怎么样？"),branches:[
            .init(id:0,answer:.init(original:"바빴지만 재미있었어요.",chinese:"虽然忙，但挺有意思。"),reply:.init(original:"정말 다행이에요.",chinese:"那真是太好了。")),
            .init(id:1,answer:.init(original:"조금 피곤했어요.",chinese:"有点累。"),reply:.init(original:"오늘은 푹 쉬세요.",chinese:"今天好好休息。"))]),
        .init(id:"ko-plan",language:.korean,title:"约时间",opening:.init(original:"내일 시간 있어요?",chinese:"明天有空吗？"),branches:[
            .init(id:0,answer:.init(original:"오후에는 괜찮아요.",chinese:"下午可以。"),reply:.init(original:"그럼 세 시에 만나요.",chinese:"那我们三点见。")),
            .init(id:1,answer:.init(original:"미안해요. 내일은 바빠요.",chinese:"抱歉，明天很忙。"),reply:.init(original:"괜찮아요. 다음에 만나요.",chinese:"没关系，下次见。"))]),
        .init(id:"ko-food",language:.korean,title:"餐厅点餐",opening:.init(original:"두 명인데 자리 있어요?",chinese:"两位，有座位吗？"),branches:[
            .init(id:0,answer:.init(original:"네, 창가 자리로 안내해 드릴게요.",chinese:"有的，带您去靠窗的位置。"),reply:.init(original:"감사합니다. 메뉴판 주세요.",chinese:"谢谢，请给我菜单。")),
            .init(id:1,answer:.init(original:"죄송하지만 조금 기다리셔야 해요.",chinese:"不好意思，需要稍等一下。"),reply:.init(original:"괜찮아요. 기다릴게요.",chinese:"没关系，我等一会儿。"))]),
        .init(id:"ko-shop",language:.korean,title:"购物试穿",opening:.init(original:"이 옷 큰 사이즈 있어요?",chinese:"这件衣服有大一码吗？"),branches:[
            .init(id:0,answer:.init(original:"네, 입어 보시겠어요?",chinese:"有的，您要试穿吗？"),reply:.init(original:"네, 탈의실이 어디예요?",chinese:"好的，试衣间在哪里？")),
            .init(id:1,answer:.init(original:"죄송해요. 지금 품절이에요.",chinese:"不好意思，现在缺货。"),reply:.init(original:"비슷한 디자인은 있어요?",chinese:"有类似的款式吗？"))]),
        .init(id:"ko-work",language:.korean,title:"工作沟通",opening:.init(original:"자료 확인하셨어요?",chinese:"您看过资料了吗？"),branches:[
            .init(id:0,answer:.init(original:"네, 두 가지 확인할 게 있어요.",chinese:"看过了，有两点要确认。"),reply:.init(original:"표시해서 보내 주세요.",chinese:"请标注后发给我。")),
            .init(id:1,answer:.init(original:"아직 못 봤어요. 오후에 확인할게요.",chinese:"还没看，下午确认。"),reply:.init(original:"네, 부탁드립니다.",chinese:"好的，麻烦您了。"))]),
        .init(id:"ko-help",language:.korean,title:"请对方说慢一点",opening:.init(original:"죄송하지만 다시 말씀해 주세요.",chinese:"不好意思，请再说一遍。"),branches:[
            .init(id:0,answer:.init(original:"네, 천천히 말씀드릴게요.",chinese:"好的，我慢慢说。"),reply:.init(original:"감사합니다. 이제 알겠어요.",chinese:"谢谢，现在明白了。")),
            .init(id:1,answer:.init(original:"메시지로 보내 드릴까요?",chinese:"要通过消息发给您吗？"),reply:.init(original:"네, 그렇게 해 주세요.",chinese:"好的，请那样做。"))])
    ]
}
struct CompanionGallery: View {
    @Environment(LearningStore.self) private var learning
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:16) {
                LanguagePicker()
                Text("选择口语伙伴").font(.title2.bold())
                Text("预设练习 · 离线情景对话").font(.caption).foregroundStyle(.secondary)
                Text("本地 AI 对话仍在设备和语言质量验证阶段。").font(.footnote).foregroundStyle(.secondary)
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
