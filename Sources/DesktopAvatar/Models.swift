import Foundation

enum Emotion: String, CaseIterable, Codable {
    case idle
    case bored
    case curious
    case amused
    case happy
    case sleepy
    case surprised
    case upset

    var koreanName: String {
        switch self {
        case .idle: "편안함"
        case .bored: "심심함"
        case .curious: "궁금함"
        case .amused: "재밌음"
        case .happy: "행복함"
        case .sleepy: "졸림"
        case .surprised: "놀람"
        case .upset: "삐침"
        }
    }
}

struct PersonalityProfile: Codable, Equatable {
    var curiosity = 0.82
    var playfulness = 0.75
    var energy = 0.68
    var shyness = 0.35
    var patience = 0.55
    var affection = 0.80
}

enum AccessPolicy: String, Codable {
    case free
    case rewarded
    case purchase
    case disabled
}

struct CharacterDefinition: Codable, Equatable {
    let id: String
    let displayName: String
    let accessPolicy: AccessPolicy
    let personality: PersonalityProfile

    static let girl = CharacterDefinition(
        id: "girl01",
        displayName: "Momo",
        accessPolicy: .free,
        personality: PersonalityProfile(shyness: 0.48, patience: 0.72)
    )

    static let boy = CharacterDefinition(
        id: "boy01",
        displayName: "Tori",
        accessPolicy: .rewarded,
        personality: PersonalityProfile()
    )

    static let cat = CharacterDefinition(
        id: "cat01",
        displayName: "Mimi",
        accessPolicy: .free,
        personality: PersonalityProfile(curiosity: 0.92, playfulness: 0.94, energy: 0.88, shyness: 0.18, patience: 0.30, affection: 0.76)
    )

    static let all = [girl, boy, cat]
}

enum AvatarAction: String, CaseIterable, Codable {
    case standing
    case walking
    case running
    case jumping
    case sitting
    case lyingLegKick
    case standingUp

    var koreanName: String {
        switch self {
        case .standing: "서 있기"
        case .walking: "걷기"
        case .running: "달리기"
        case .jumping: "점프"
        case .sitting: "앉기"
        case .lyingLegKick: "엎드려 발 흔들기"
        case .standingUp: "일어나기"
        }
    }
}

enum AvatarEvent: Equatable {
    case pointerEntered
    case pointerExited
    case clicked
    case doubleClicked
    case dragStarted
    case dragEnded
    case tick(TimeInterval)
}

struct AvatarSnapshot: Equatable {
    var emotion: Emotion
    var emotionStartedAt: TimeInterval
    var lastInteractionAt: TimeInterval
    var blink: Double
    var lookX: Double
    var lookY: Double
    var bounce: Double
    var wave: Double
    var isDragging: Bool
    var message: String?
    var action: AvatarAction
    var actionPhase: Double
}
