import Foundation

enum StarterContent {
    static let allEntries: [LearningEntry] = [
        // Cantonese: original starter expressions, Hong Kong colloquial usage.
        .init(id:"yue-001",language:.cantonese,kind:.word,category:"问候",original:"你好",pronunciation:"nei5 hou2",chinese:"你好",isFreeSample:true),
        .init(id:"yue-002",language:.cantonese,kind:.word,category:"日常",original:"唔该",pronunciation:"m4 goi1",chinese:"劳驾；谢谢（接受服务时）",isFreeSample:true),
        .init(id:"yue-003",language:.cantonese,kind:.word,category:"日常",original:"多谢",pronunciation:"do1 ze6",chinese:"多谢（感谢礼物或心意）",isFreeSample:true),
        .init(id:"yue-004",language:.cantonese,kind:.word,category:"日常",original:"食饭",pronunciation:"sik6 faan6",chinese:"吃饭",isFreeSample:true),
        .init(id:"yue-005",language:.cantonese,kind:.word,category:"日常",original:"返工",pronunciation:"faan1 gung1",chinese:"上班",isFreeSample:true),
        .init(id:"yue-006",language:.cantonese,kind:.word,category:"日常",original:"收工",pronunciation:"sau1 gung1",chinese:"下班",isFreeSample:true),
        .init(id:"yue-007",language:.cantonese,kind:.phrase,category:"问候",original:"早晨",pronunciation:"zou2 san4",chinese:"早上好",isFreeSample:true),
        .init(id:"yue-008",language:.cantonese,kind:.phrase,category:"日常",original:"等阵见",pronunciation:"dang2 zan6 gin3",chinese:"待会儿见",isFreeSample:true),
        .init(id:"yue-009",language:.cantonese,kind:.phrase,category:"餐饮",original:"我想饮杯冻奶茶",pronunciation:"ngo5 soeng2 jam2 bui1 dung3 naai5 caa4",chinese:"我想喝一杯冻奶茶",isFreeSample:true),
        .init(id:"yue-010",language:.cantonese,kind:.phrase,category:"交流",original:"你今日得唔得闲呀？",pronunciation:"nei5 gam1 jat6 dak1 m4 dak1 haan4 aa3",chinese:"你今天有空吗？",isFreeSample:true),
        .init(id:"ja-001",language:.japanese,kind:.word,category:"问候",original:"こんにちは",pronunciation:"konnichiwa",chinese:"你好",isFreeSample:true),
        .init(id:"ja-002",language:.japanese,kind:.word,category:"日常",original:"ありがとう",pronunciation:"arigatou",chinese:"谢谢",isFreeSample:true),
        .init(id:"ja-003",language:.japanese,kind:.word,category:"日常",original:"おいしい",pronunciation:"oishii",chinese:"好吃",isFreeSample:true),
        .init(id:"ja-004",language:.japanese,kind:.word,category:"日常",original:"仕事",pronunciation:"しごと · shigoto",chinese:"工作",isFreeSample:true),
        .init(id:"ja-005",language:.japanese,kind:.phrase,category:"问候",original:"おはようございます",pronunciation:"ohayou gozaimasu",chinese:"早上好（礼貌）",isFreeSample:true),
        .init(id:"ja-006",language:.japanese,kind:.phrase,category:"交流",original:"今日は少し忙しいです",pronunciation:"きょうは すこし いそがしいです · kyou wa sukoshi isogashii desu",chinese:"今天有点忙",isFreeSample:true),
        .init(id:"ko-001",language:.korean,kind:.word,category:"问候",original:"안녕하세요",pronunciation:"annyeonghaseyo",chinese:"你好（礼貌）",isFreeSample:true),
        .init(id:"ko-002",language:.korean,kind:.word,category:"日常",original:"감사합니다",pronunciation:"gamsahamnida",chinese:"谢谢（正式礼貌）",isFreeSample:true),
        .init(id:"ko-003",language:.korean,kind:.word,category:"日常",original:"맛있어요",pronunciation:"masisseoyo",chinese:"好吃",isFreeSample:true),
        .init(id:"ko-004",language:.korean,kind:.word,category:"日常",original:"친구",pronunciation:"chingu",chinese:"朋友",isFreeSample:true),
        .init(id:"ko-005",language:.korean,kind:.phrase,category:"问候",original:"좋은 아침이에요",pronunciation:"joeun achimieyo",chinese:"早上好",isFreeSample:true),
        .init(id:"ko-006",language:.korean,kind:.phrase,category:"交流",original:"오늘은 조금 바빠요",pronunciation:"oneureun jogeum bappayo",chinese:"今天有点忙",isFreeSample:true)
    ]

    static func entries(language: LearningLanguage, kind: LearningContentKind? = nil) -> [LearningEntry] {
        allEntries.filter { $0.language == language && (kind == nil || $0.kind == kind) }
    }
}
