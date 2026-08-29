import XCTest
@testable import DesktopAvatar

final class EmotionEngineTests: XCTestCase {
    func testAllRequiredEmotionsExist() {
        XCTAssertEqual(Set(Emotion.allCases), Set([.idle, .bored, .curious, .amused, .happy, .sleepy, .surprised, .upset]))
    }

    func testClickProducesSurpriseThenRecovers() {
        let engine = EmotionEngine(now: 100)
        engine.handle(.clicked, now: 101)
        XCTAssertEqual(engine.snapshot.emotion, .surprised)
        engine.handle(.tick(102))
        XCTAssertEqual(engine.snapshot.emotion, .happy)
    }

    func testDoubleClickIsAmusing() {
        let engine = EmotionEngine(now: 10)
        engine.handle(.doubleClicked, now: 11)
        XCTAssertEqual(engine.snapshot.emotion, .amused)
    }

    func testLongQuietTimeBecomesBoredThenSleepy() {
        let engine = EmotionEngine(now: 0)
        engine.handle(.tick(30))
        XCTAssertEqual(engine.snapshot.emotion, .bored)
        engine.handle(.tick(31))
        XCTAssertEqual(engine.snapshot.emotion, .sleepy)
    }

    func testGirlAndBoyAreUnlockedFromJSON() {
        XCTAssertEqual(CharacterDefinition.all.first, .girl)
        XCTAssertEqual(CharacterDefinition.girl.accessPolicy, .free)
        XCTAssertFalse(CharacterDefinition.girl.locked)
        XCTAssertEqual(CharacterDefinition.boy.accessPolicy, .free)
        XCTAssertFalse(CharacterDefinition.boy.locked)
        XCTAssertEqual(CharacterDefinition.cat.accessPolicy, .free)
        XCTAssertEqual(CharacterDefinition.all.count, 4)
    }

    func testJSONDefinesAnimatedSpritesReactionsAndDialogue() {
        XCTAssertEqual(CharacterDefinition.girl.animations["swing"]?.frames, [1])
        XCTAssertEqual(CharacterDefinition.girl.animations["running"]?.frames.count, 8)
        XCTAssertEqual(CharacterDefinition.boy.animations["idle"]?.frames, [9, 10])
        XCTAssertEqual(CharacterDefinition.boy.animations["idle"]?.fps, 7)
        XCTAssertEqual(CharacterDefinition.boy.animations["running"]?.frames, [0, 1, 2, 4, 5, 6])
        XCTAssertEqual(CharacterDefinition.boy.animations["running"]?.bottomInsetPixels, 28)
        XCTAssertEqual(CharacterDefinition.boy.animations["lyingLegKick"]?.frames, [9, 10])
        XCTAssertEqual(CharacterDefinition.boy.screenMovement.runningSpeed, 1.8)
        XCTAssertEqual(CharacterDefinition.boy.runningBottomPadding, 0.18)
        XCTAssertEqual(CharacterDefinition.cat.screenMovement.runningSpeed, 0)
        XCTAssertTrue(CharacterDefinition.girl.reactions.contains(.curious))
        XCTAssertFalse(CharacterDefinition.boy.dialogues.isEmpty)
        XCTAssertEqual(Set(CharacterDefinition.cat.animations["idle"]?.frames ?? []), Set(0...7))
        XCTAssertEqual(CharacterDefinition.cat.animations["idle"]?.frames.count, 40)
        XCTAssertEqual(CharacterDefinition.cat.animations["running"]?.frames.count, 8)
        XCTAssertEqual(Set(CharacterDefinition.dog.animations["idle"]?.frames ?? []), Set(0...7))
        XCTAssertEqual(CharacterDefinition.dog.animations["idle"]?.frames.count, 40)
        XCTAssertEqual(CharacterDefinition.dog.animations["running"]?.frames.count, 8)
    }

    func testAutomaticTicksDoNotShowMessages() {
        let engine = EmotionEngine(character: CharacterDefinition.cat, now: 0)
        XCTAssertNil(engine.snapshot.message)
        engine.handle(.tick(30))
        XCTAssertNil(engine.snapshot.message)
        engine.handle(.clicked, now: 31)
        XCTAssertNotNil(engine.snapshot.message)
    }

    func testClickDialogueUsesTimeAndSituationCandidates() {
        let engine = EmotionEngine(character: CharacterDefinition.girl, now: 0)
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = Calendar.current.timeZone
        components.year = 2026
        components.month = 8
        components.day = 29
        components.hour = 8
        let morning = components.date!
        let message = engine.randomClickDialogue(date: morning)
        let allowedKeys = ["clicked", "time.morning", "idle", "action.swing"]
        let allowed = allowedKeys.flatMap { CharacterDefinition.girl.dialogues[$0] ?? [] }
        XCTAssertTrue(allowed.contains(message))
    }

    func testUnsupportedSystemLanguageFallsBackToEsperanto() {
        XCTAssertEqual(AppLanguage.resolve("fr-FR"), .esperanto)
        XCTAssertEqual(AppLanguage.resolve("ko-KR"), .korean)
        XCTAssertEqual(AppLanguage.resolve("en-US"), .english)
        XCTAssertEqual(AppLanguage.resolve("ja-JP"), .japanese)
        XCTAssertEqual(AppLanguage.resolve("zh-CN"), .chinese)
    }

    func testActionCycleIncludesRequestedBehaviors() {
        let engine = EmotionEngine(now: 0)
        let samples: [(Double, AvatarAction)] = [(1, .standing), (5, .walking), (9, .running), (12, .jumping), (14, .sitting), (18, .lyingLegKick), (25, .standingUp)]
        for (time, action) in samples {
            engine.handle(.tick(time))
            XCTAssertEqual(engine.snapshot.action, action)
        }
    }
}
