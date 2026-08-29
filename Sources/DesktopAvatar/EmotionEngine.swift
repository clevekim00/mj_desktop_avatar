import Foundation

final class EmotionEngine {
    private(set) var snapshot: AvatarSnapshot
    private(set) var personality: PersonalityProfile
    private var dialogues: [String: [String]]
    private var previousEmotion: Emotion = .idle
    private var nextBlinkAt: TimeInterval
    private var messageUntil: TimeInterval = 0
    private var lockedPreviewEmotion: Emotion?
    private let behaviorEpoch: TimeInterval
    private var lockedPreviewAction: AvatarAction?

    init(personality: PersonalityProfile = PersonalityProfile(), dialogues: [String: [String]] = [:], now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        self.personality = personality
        self.dialogues = dialogues
        behaviorEpoch = now
        snapshot = AvatarSnapshot(
            emotion: .idle,
            emotionStartedAt: now,
            lastInteractionAt: now,
            blink: 0,
            lookX: 0,
            lookY: 0,
            bounce: 0,
            wave: 0,
            isDragging: false,
            message: nil,
            action: .standing,
            actionPhase: 0
        )
        nextBlinkAt = now + 2.4
        messageUntil = 0
    }

    convenience init(character: CharacterDefinition, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        self.init(personality: character.personality, dialogues: character.dialogues, now: now)
    }

    func configure(character: CharacterDefinition) {
        personality = character.personality
        dialogues = character.dialogues
        snapshot.message = nil
        messageUntil = 0
    }

    func handle(_ event: AvatarEvent, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        switch event {
        case .pointerEntered:
            snapshot.lastInteractionAt = now
            transition(to: .curious, now: now)
        case .pointerExited:
            snapshot.lookX = 0
            snapshot.lookY = 0
        case .clicked:
            snapshot.lastInteractionAt = now
            if snapshot.emotion == .upset {
                transition(to: .happy, now: now, message: randomClickDialogue(date: Date(), fallback: "헤헤, 괜찮아!"))
            } else {
                transition(to: .surprised, now: now, message: randomClickDialogue(date: Date(), fallback: "앗!"))
            }
        case .doubleClicked:
            snapshot.lastInteractionAt = now
            transition(to: .amused, now: now, message: randomClickDialogue(date: Date(), fallback: "😊"))
        case .dragStarted:
            snapshot.lastInteractionAt = now
            snapshot.isDragging = true
            transition(to: .surprised, now: now)
        case .dragEnded:
            snapshot.lastInteractionAt = now
            snapshot.isDragging = false
            transition(to: .happy, now: now)
        case let .tick(time):
            update(at: time)
        }
    }

    func updatePointer(normalizedX: Double, normalizedY: Double) {
        snapshot.lookX = max(-1, min(1, normalizedX))
        snapshot.lookY = max(-1, min(1, normalizedY))
    }

    func forceEmotionForPreview(_ emotion: Emotion, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        snapshot.emotion = emotion
        snapshot.emotionStartedAt = now
        snapshot.lastInteractionAt = now
        snapshot.message = nil
        messageUntil = 0
    }

    func lockEmotionForPreview(_ emotion: Emotion, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        lockedPreviewEmotion = emotion
        forceEmotionForPreview(emotion, now: now)
    }

    func forceActionForPreview(_ action: AvatarAction) {
        lockedPreviewAction = action
        snapshot.action = action
        snapshot.actionPhase = 0
        snapshot.message = nil
    }

    private func update(at now: TimeInterval) {
        let age = now - snapshot.emotionStartedAt
        let quiet = now - snapshot.lastInteractionAt

        if now >= messageUntil { snapshot.message = nil }

        let blinkPhase = now - nextBlinkAt
        if blinkPhase >= 0, blinkPhase < 0.18 {
            snapshot.blink = sin((blinkPhase / 0.18) * .pi)
        } else {
            snapshot.blink = 0
            if blinkPhase >= 0.18 { nextBlinkAt = now + 2.2 + personality.shyness * 1.8 }
        }

        snapshot.bounce = sin(now * (snapshot.emotion == .amused ? 8.0 : 2.4))
        snapshot.wave = snapshot.emotion == .happy || snapshot.emotion == .amused
            ? sin(now * 7.0) : sin(now * 1.2) * 0.12

        updateAction(at: now)

        if let lockedPreviewEmotion {
            snapshot.emotion = lockedPreviewEmotion
            return
        }

        switch snapshot.emotion {
        case .surprised where age > 0.75:
            transition(to: previousEmotion == .sleepy ? .idle : .happy, now: now)
        case .amused where age > 3.2:
            transition(to: .happy, now: now)
        case .happy where age > 4.5:
            transition(to: .idle, now: now)
        case .curious where age > 3.8:
            transition(to: .idle, now: now)
        case .upset where age > 4.0:
            transition(to: .idle, now: now)
        case .bored where quiet > 22:
            transition(to: .sleepy, now: now)
        case .sleepy:
            break
        default:
            if quiet > 12 / max(0.5, 1.25 - personality.patience), snapshot.emotion == .idle {
                transition(to: .bored, now: now)
            }
        }
    }

    private func updateAction(at now: TimeInterval) {
        if let lockedPreviewAction {
            snapshot.action = lockedPreviewAction
            snapshot.actionPhase = now.truncatingRemainder(dividingBy: 1)
            return
        }
        let cycle = (now - behaviorEpoch).truncatingRemainder(dividingBy: 27)
        let action: AvatarAction
        let start: Double
        let duration: Double
        switch cycle {
        case 0..<4: (action, start, duration) = (.standing, 0, 4)
        case 4..<8: (action, start, duration) = (.walking, 4, 4)
        case 8..<11: (action, start, duration) = (.running, 8, 3)
        case 11..<13: (action, start, duration) = (.jumping, 11, 2)
        case 13..<16: (action, start, duration) = (.sitting, 13, 3)
        case 16..<24: (action, start, duration) = (.lyingLegKick, 16, 8)
        default: (action, start, duration) = (.standingUp, 24, 3)
        }
        snapshot.action = action
        snapshot.actionPhase = (cycle - start) / duration
    }

    private func transition(to emotion: Emotion, now: TimeInterval, message: String? = nil) {
        guard emotion != snapshot.emotion || message != nil else { return }
        previousEmotion = snapshot.emotion
        snapshot.emotion = emotion
        snapshot.emotionStartedAt = now
        if let message {
            snapshot.message = message
            messageUntil = now + 2.2
        }
    }

    private func dialogue(for emotion: Emotion, fallback: String) -> String {
        dialogues[emotion.rawValue]?.randomElement() ?? fallback
    }

    func randomClickDialogue(date: Date, fallback: String = "안녕!") -> String {
        let hour = Calendar.current.component(.hour, from: date)
        let timeKey: String
        switch hour {
        case 5..<12: timeKey = "time.morning"
        case 12..<18: timeKey = "time.afternoon"
        case 18..<22: timeKey = "time.evening"
        default: timeKey = "time.night"
        }

        var keys = ["clicked", timeKey, "emotion.\(snapshot.emotion.rawValue)", "action.\(snapshot.action.rawValue)"]
        if snapshot.action != .running, dialogues["action.swing"] != nil {
            keys.append("action.swing")
        }
        let candidates = keys.flatMap { dialogues[$0] ?? [] }
        return candidates.randomElement() ?? dialogue(for: snapshot.emotion, fallback: fallback)
    }
}
