import Foundation

enum AppLanguage: String, CaseIterable {
    case esperanto = "eo"
    case english = "en"
    case japanese = "ja"
    case chinese = "zh"
    case korean = "ko"

    static var system: AppLanguage { resolve(Locale.preferredLanguages.first) }

    static func resolve(_ identifier: String?) -> AppLanguage {
        let code = identifier?.lowercased() ?? "eo"
        if code.hasPrefix("en") { return .english }
        if code.hasPrefix("ja") { return .japanese }
        if code.hasPrefix("zh") { return .chinese }
        if code.hasPrefix("ko") { return .korean }
        if code.hasPrefix("eo") { return .esperanto }
        return .esperanto
    }

    var nativeName: String {
        switch self {
        case .esperanto: "Esperanto"
        case .english: "English"
        case .japanese: "日本語"
        case .chinese: "中文"
        case .korean: "한국어"
        }
    }
}

enum L10n {
    static var language = AppLanguage.system

    typealias Texts = [AppLanguage: String]
    private static let values: [String: Texts] = [
        "appTitle": [.esperanto: "Labortabla ludilo", .english: "Desktop Toy", .japanese: "デスクトップトイ", .chinese: "桌面玩偶", .korean: "데스크톱 토이"],
        "greet": [.esperanto: "Saluti", .english: "Say hello", .japanese: "あいさつする", .chinese: "打招呼", .korean: "인사하기"],
        "toggle": [.esperanto: "Montri/kaŝi rolulon", .english: "Show/hide character", .japanese: "キャラクターを表示／隠す", .chinese: "显示/隐藏角色", .korean: "캐릭터 보이기/숨기기"],
        "reset": [.esperanto: "Restarigi pozicion", .english: "Reset position", .japanese: "位置をリセット", .chinese: "重置位置", .korean: "위치 초기화"],
        "settings": [.esperanto: "Agordoj…", .english: "Settings…", .japanese: "設定…", .chinese: "设置…", .korean: "설정…"],
        "emotionPreview": [.esperanto: "Antaŭrigardi emocion", .english: "Preview emotion", .japanese: "感情をプレビュー", .chinese: "预览情绪", .korean: "감정 미리보기"],
        "actionPreview": [.esperanto: "Antaŭrigardi agon", .english: "Preview action", .japanese: "動作をプレビュー", .chinese: "预览动作", .korean: "행동 미리보기"],
        "quit": [.esperanto: "Forlasi", .english: "Quit", .japanese: "終了", .chinese: "退出", .korean: "종료"],
        "chooseCharacter": [.esperanto: "Elektu rolulon", .english: "Choose your character", .japanese: "キャラクター選択", .chinese: "选择角色", .korean: "캐릭터 선택"],
        "free": [.esperanto: "SENPAGA", .english: "FREE", .japanese: "無料", .chinese: "免费", .korean: "무료"],
        "rewarded": [.esperanto: "Spektu reklamon por malŝlosi", .english: "Watch an ad to unlock", .japanese: "広告を見て解除", .chinese: "观看广告解锁", .korean: "광고를 보고 잠금 해제"],
        "unlock24": [.esperanto: "Malŝlosi dum 24 horoj", .english: "Unlock for 24 hours", .japanese: "24時間ロック解除", .chinese: "解锁24小时", .korean: "24시간 잠금 해제"],
        "unlocked": [.esperanto: "Malŝlosita", .english: "Unlocked", .japanese: "解除済み", .chinese: "已解锁", .korean: "잠금 해제됨"],
        "selected": [.esperanto: "Elektita", .english: "Selected", .japanese: "選択中", .chinese: "已选择", .korean: "선택됨"],
        "select": [.esperanto: "Elekti", .english: "Select", .japanese: "選択", .chinese: "选择", .korean: "선택"],
        "language": [.esperanto: "Lingvo", .english: "Language", .japanese: "言語", .chinese: "语言", .korean: "언어"],
        "characterSize": [.esperanto: "Grando", .english: "Character size", .japanese: "キャラクターサイズ", .chinese: "角色大小", .korean: "캐릭터 크기"],
        "languageNote": [.esperanto: "Sistemo aŭ konservita elekto · Esperanto defaŭlte", .english: "System or saved choice · Esperanto fallback", .japanese: "システムまたは保存した設定・既定はエスペラント", .chinese: "系统或已保存设置 · 默认世界语", .korean: "시스템 또는 저장된 설정 · 기본 언어 에스페란토어"],
        "momo": [.esperanto: "Momo", .english: "Momo", .japanese: "モモ", .chinese: "桃桃", .korean: "모모"],
        "tori": [.esperanto: "Tori", .english: "Tori", .japanese: "トリ", .chinese: "托里", .korean: "토리"],
        "mimi": [.esperanto: "Mimi", .english: "Mimi", .japanese: "ミミ", .chinese: "咪咪", .korean: "미미"]
    ]

    static func text(_ key: String) -> String { values[key]?[language] ?? values[key]?[.esperanto] ?? key }

    static func emotion(_ emotion: Emotion) -> String {
        let map: [Emotion: Texts] = [
            .idle: [.esperanto: "Trankvila", .english: "Idle", .japanese: "落ち着き", .chinese: "平静", .korean: "편안함"],
            .bored: [.esperanto: "Enua", .english: "Bored", .japanese: "退屈", .chinese: "无聊", .korean: "심심함"],
            .curious: [.esperanto: "Scivolema", .english: "Curious", .japanese: "好奇心", .chinese: "好奇", .korean: "궁금함"],
            .amused: [.esperanto: "Amuzita", .english: "Amused", .japanese: "楽しい", .chinese: "有趣", .korean: "재밌음"],
            .happy: [.esperanto: "Feliĉa", .english: "Happy", .japanese: "幸せ", .chinese: "开心", .korean: "행복함"],
            .sleepy: [.esperanto: "Dormema", .english: "Sleepy", .japanese: "眠い", .chinese: "困倦", .korean: "졸림"],
            .surprised: [.esperanto: "Surprizita", .english: "Surprised", .japanese: "びっくり", .chinese: "惊讶", .korean: "놀람"],
            .upset: [.esperanto: "Ĉagrenita", .english: "Upset", .japanese: "不機嫌", .chinese: "不高兴", .korean: "삐침"]
        ]
        return map[emotion]?[language] ?? map[emotion]?[.esperanto] ?? emotion.rawValue
    }

    static func action(_ action: AvatarAction) -> String {
        let map: [AvatarAction: Texts] = [
            .standing: [.esperanto: "Stari", .english: "Standing", .japanese: "立つ", .chinese: "站立", .korean: "서 있기"],
            .walking: [.esperanto: "Marŝi", .english: "Walking", .japanese: "歩く", .chinese: "走路", .korean: "걷기"],
            .running: [.esperanto: "Kuri", .english: "Running", .japanese: "走る", .chinese: "跑步", .korean: "달리기"],
            .jumping: [.esperanto: "Salti", .english: "Jumping", .japanese: "ジャンプ", .chinese: "跳跃", .korean: "점프"],
            .sitting: [.esperanto: "Sidi", .english: "Sitting", .japanese: "座る", .chinese: "坐下", .korean: "앉기"],
            .lyingLegKick: [.esperanto: "Kuŝi kaj svingi piedojn", .english: "Lying and kicking feet", .japanese: "寝転んで足を振る", .chinese: "趴着摇腿", .korean: "엎드려 발 흔들기"],
            .standingUp: [.esperanto: "Ekstari", .english: "Standing up", .japanese: "起き上がる", .chinese: "起身", .korean: "일어나기"]
        ]
        return map[action]?[language] ?? map[action]?[.esperanto] ?? action.rawValue
    }
}
