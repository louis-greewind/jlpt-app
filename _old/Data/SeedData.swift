import Foundation

/// Starter content. Extend these arrays (or load them from JSON) to grow the course.
enum SeedData {
    private static func v(_ l: JLPTLevel, _ w: String, _ r: String, _ m: String) -> VocabItem {
        VocabItem(level: l, word: w, reading: r, meaning: m)
    }
    private static func k(_ l: JLPTLevel, _ c: String, _ on: String, _ kun: String, _ m: String) -> KanjiItem {
        KanjiItem(level: l, kanji: c, onyomi: on, kunyomi: kun, meaning: m)
    }
    private static func g(_ l: JLPTLevel, _ p: String, _ m: String, _ e: String, _ t: String) -> GrammarItem {
        GrammarItem(level: l, pattern: p, meaning: m, example: e, translation: t)
    }
    private static func q(_ l: JLPTLevel, _ prompt: String, _ choices: [String], _ ans: Int, _ why: String) -> Question {
        Question(level: l, section: .grammar, prompt: prompt, choices: choices, answer: ans, explanation: why)
    }

    static let vocab: [VocabItem] = [
        // N5
        v(.n5, "水", "みず", "water"), v(.n5, "食べる", "たべる", "to eat"),
        v(.n5, "飲む", "のむ", "to drink"), v(.n5, "学校", "がっこう", "school"),
        v(.n5, "先生", "せんせい", "teacher"), v(.n5, "友達", "ともだち", "friend"),
        v(.n5, "毎日", "まいにち", "every day"), v(.n5, "大きい", "おおきい", "big"),
        v(.n5, "小さい", "ちいさい", "small"), v(.n5, "新しい", "あたらしい", "new"),
        v(.n5, "電車", "でんしゃ", "train"), v(.n5, "天気", "てんき", "weather"),
        v(.n5, "買い物", "かいもの", "shopping"), v(.n5, "本", "ほん", "book"),
        v(.n5, "時間", "じかん", "time"), v(.n5, "旅行", "りょこう", "travel"),
        v(.n5, "電話", "でんわ", "telephone"), v(.n5, "安い", "やすい", "cheap"),
        v(.n5, "忙しい", "いそがしい", "busy"), v(.n5, "病院", "びょういん", "hospital"),
        // N4
        v(.n4, "経験", "けいけん", "experience"), v(.n4, "会議", "かいぎ", "meeting"),
        v(.n4, "届ける", "とどける", "to deliver"), v(.n4, "続ける", "つづける", "to continue"),
        v(.n4, "準備", "じゅんび", "preparation"), v(.n4, "お祝い", "おいわい", "celebration"),
        v(.n4, "締め切り", "しめきり", "deadline"), v(.n4, "雑誌", "ざっし", "magazine"),
        v(.n4, "忘れ物", "わすれもの", "lost/forgotten item"), v(.n4, "予約", "よやく", "reservation"),
        // N3
        v(.n3, "環境", "かんきょう", "environment"), v(.n3, "関係", "かんけい", "relationship"),
        v(.n3, "説明", "せつめい", "explanation"), v(.n3, "結果", "けっか", "result"),
        v(.n3, "習慣", "しゅうかん", "habit"), v(.n3, "参加", "さんか", "participation"),
        // N2
        v(.n2, "維持", "いじ", "maintenance"), v(.n2, "影響", "えいきょう", "influence"),
        v(.n2, "解決", "かいけつ", "solution"), v(.n2, "根拠", "こんきょ", "basis, grounds"),
        v(.n2, "傾向", "けいこう", "tendency"), v(.n2, "貢献", "こうけん", "contribution"),
        // N1
        v(.n1, "概念", "がいねん", "concept"), v(.n1, "把握", "はあく", "grasp, understanding"),
        v(.n1, "妥協", "だきょう", "compromise"), v(.n1, "懸念", "けねん", "concern, worry"),
        v(.n1, "顕著", "けんちょ", "remarkable, striking"), v(.n1, "抑制", "よくせい", "restraint, suppression"),
    ]

    static let kanji: [KanjiItem] = [
        k(.n5, "日", "ニチ・ジツ", "ひ・か", "day, sun"), k(.n5, "月", "ゲツ・ガツ", "つき", "moon, month"),
        k(.n5, "火", "カ", "ひ", "fire"), k(.n5, "水", "スイ", "みず", "water"),
        k(.n5, "木", "モク", "き", "tree, wood"), k(.n5, "金", "キン", "かね", "gold, money"),
        k(.n5, "土", "ド", "つち", "earth, soil"), k(.n5, "山", "サン", "やま", "mountain"),
        k(.n5, "川", "セン", "かわ", "river"), k(.n5, "人", "ジン・ニン", "ひと", "person"),
        k(.n5, "大", "ダイ", "おお.きい", "big"), k(.n5, "小", "ショウ", "ちい.さい", "small"),
        k(.n4, "動", "ドウ", "うご.く", "move"), k(.n4, "社", "シャ", "やしろ", "company, shrine"),
        k(.n4, "病", "ビョウ", "や.む", "illness"), k(.n4, "屋", "オク", "や", "shop, roof"),
        k(.n4, "海", "カイ", "うみ", "sea"), k(.n4, "思", "シ", "おも.う", "think"),
        k(.n4, "旅", "リョ", "たび", "trip"), k(.n4, "味", "ミ", "あじ", "taste"),
        k(.n3, "勢", "セイ", "いきお.い", "force, energy"), k(.n3, "演", "エン", "—", "perform"),
        k(.n3, "提", "テイ", "さ.げる", "present, carry"), k(.n3, "確", "カク", "たし.か", "certain"),
        k(.n3, "識", "シキ", "—", "know, discriminate"),
        k(.n2, "概", "ガイ", "—", "outline, approximately"), k(.n2, "慎", "シン", "つつし.む", "prudent"),
        k(.n2, "緩", "カン", "ゆる.い", "loose, lenient"), k(.n2, "派", "ハ", "—", "faction, group"),
        k(.n2, "懸", "ケン・ケ", "か.ける", "hang, depend"),
        k(.n1, "脆", "ゼイ", "もろ.い", "brittle, fragile"), k(.n1, "侮", "ブ", "あなど.る", "despise"),
        k(.n1, "繕", "ゼン", "つくろ.う", "mend, repair"), k(.n1, "憂", "ユウ", "うれ.える", "grieve, anxiety"),
        k(.n1, "嘲", "チョウ", "あざけ.る", "ridicule"),
    ]

    static let grammar: [GrammarItem] = [
        g(.n5, "～ます", "polite verb ending", "毎日、水を飲みます。", "I drink water every day."),
        g(.n5, "～たい", "want to do", "日本へ行きたいです。", "I want to go to Japan."),
        g(.n5, "～ています", "ongoing action / state", "今、本を読んでいます。", "I am reading a book now."),
        g(.n5, "～てください", "please do ~", "ここに名前を書いてください。", "Please write your name here."),
        g(.n5, "～ましょう", "let's ~", "一緒に食べましょう。", "Let's eat together."),
        g(.n5, "～から", "because ~", "忙しいですから、行きません。", "I'm busy, so I won't go."),
        g(.n5, "～ないでください", "please don't ~", "ここで写真を撮らないでください。", "Please don't take photos here."),
        g(.n5, "～ことができる", "can do ~", "日本語を話すことができます。", "I can speak Japanese."),
        g(.n4, "～なければなりません", "must do ~", "宿題をしなければなりません。", "I must do my homework."),
        g(.n4, "～たことがある", "have done ~ (experience)", "京都へ行ったことがあります。", "I have been to Kyoto."),
        g(.n4, "～ので", "because ~ (softer)", "雨なので、家にいます。", "Since it's raining, I'll stay home."),
        g(.n4, "～ようと思う", "I'm thinking of doing ~", "来年、留学しようと思っています。", "I'm thinking of studying abroad next year."),
        g(.n3, "～ばかり", "only / always doing ~", "彼はゲームばかりしている。", "He does nothing but play games."),
        g(.n3, "～わけではない", "it's not that ~", "嫌いなわけではない。", "It's not that I dislike it."),
        g(.n2, "～につれて", "as ~ (change in parallel)", "年を取るにつれて、体力が落ちる。", "As one ages, stamina declines."),
        g(.n2, "～をはじめ", "starting with ~", "社長をはじめ、全員が参加した。", "Everyone, starting with the president, took part."),
        g(.n1, "～を余儀なくされる", "be forced to ~", "台風で、中止を余儀なくされた。", "We were forced to cancel due to the typhoon."),
        g(.n1, "～ざるを得ない", "have no choice but to ~", "認めざるを得ない。", "I have no choice but to admit it."),
    ]

    static let grammarQuestions: [Question] = [
        q(.n5, "水＿＿飲みます。", ["を", "が", "に", "で"], 0, "「を」 marks the direct object of 飲みます."),
        q(.n5, "日本へ行き＿＿＿です。 (I want to go)", ["たい", "ます", "ない", "ました"], 0, "Verb stem + たい = want to."),
        q(.n5, "明日、一緒に映画を見＿＿＿。 (Let's)", ["ましょう", "ません", "ました", "たい"], 0, "Verb stem + ましょう = let's."),
        q(.n5, "ここで写真を撮ら＿＿＿ください。", ["ないで", "なくて", "ません", "ずに"], 0, "Verb ない-form + でください = please don't."),
        q(.n5, "私は学校＿＿＿行きます。 (to school)", ["へ", "を", "と", "も"], 0, "「へ」 marks direction of movement."),
        q(.n5, "今、テレビを見＿＿＿＿。 (I am watching)", ["ています", "ました", "ましょう", "たいです"], 0, "て-form + います = ongoing action."),
        q(.n4, "雨が降っている＿＿＿、出かけません。", ["ので", "のに", "ても", "ながら"], 0, "「ので」 gives a reason (since)."),
        q(.n4, "毎日宿題をしなければ＿＿＿。", ["なりません", "できません", "いいです", "ありません"], 0, "～なければなりません = must."),
        q(.n4, "日本へ行った＿＿＿があります。", ["こと", "もの", "ところ", "ため"], 0, "～たことがある = have done (experience)."),
        q(.n3, "彼は遊んで＿＿＿いる。 (does nothing but play)", ["ばかり", "だけ", "しか", "ほど"], 0, "Vて + ばかりいる = does nothing but V."),
        q(.n3, "高いからといって、品質がいい＿＿＿ではない。", ["わけ", "はず", "つもり", "ため"], 0, "～わけではない = it doesn't necessarily mean."),
        q(.n2, "経済が発展する＿＿＿、生活は便利になった。", ["につれて", "にとって", "について", "によって"], 0, "～につれて = as (one changes, another changes)."),
        q(.n2, "校長先生＿＿＿、多くの先生が出席した。", ["をはじめ", "にたいして", "にかけて", "をめぐって"], 0, "～をはじめ = starting with."),
        q(.n1, "台風で試合は中止を＿＿＿。", ["余儀なくされた", "余儀なくした", "余儀ない", "余儀なく"], 0, "～を余儀なくされる = be forced to."),
        q(.n1, "彼の努力は認め＿＿＿。", ["ざるを得ない", "ないにきまっている", "ようがない", "まい"], 0, "～ざるを得ない = cannot help but."),
    ]
}
