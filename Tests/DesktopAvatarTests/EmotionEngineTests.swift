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

    func testGirlIsDefaultFreeCharacterAndBoyRequiresReward() {
        XCTAssertEqual(CharacterDefinition.all.first, .girl)
        XCTAssertEqual(CharacterDefinition.girl.accessPolicy, .free)
        XCTAssertEqual(CharacterDefinition.boy.accessPolicy, .rewarded)
        XCTAssertEqual(CharacterDefinition.cat.accessPolicy, .free)
        XCTAssertEqual(CharacterDefinition.all.count, 3)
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
