import XCTest
@testable import IntermezzoKit

final class BreakFlowPolicyTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    // MARK: Idle time never includes a break

    func testIdleTimeStartsAgainWhenABreakEnds() {
        let ended = now.addingTimeInterval(-40)
        XCTAssertEqual(AwayPolicy.effectiveIdle(idleSeconds: 900, now: now, lastBreakEnd: ended), 40)
    }

    func testIdleTimeIsUntouchedLongAfterABreak() {
        let ended = now.addingTimeInterval(-3600)
        XCTAssertEqual(AwayPolicy.effectiveIdle(idleSeconds: 120, now: now, lastBreakEnd: ended), 120)
        XCTAssertEqual(AwayPolicy.effectiveIdle(idleSeconds: 120, now: now, lastBreakEnd: nil), 120)
    }

    func testABreakEndInTheFutureCountsAsNow() {
        XCTAssertEqual(AwayPolicy.effectiveIdle(idleSeconds: 120, now: now, lastBreakEnd: now.addingTimeInterval(60)), 0)
    }

    // MARK: "Count it as a break" offer

    func testTheOfferHoldsForAFewMinutes() {
        let offered = now.addingTimeInterval(-60)
        XCTAssertTrue(AwayPolicy.offerStillValid(offeredAt: offered, now: now, lastCycleReset: nil))
    }

    func testTheOfferExpires() {
        let offered = now.addingTimeInterval(-(AwayPolicy.creditOfferLifetime + 1))
        XCTAssertFalse(AwayPolicy.offerStillValid(offeredAt: offered, now: now, lastCycleReset: nil))
    }

    func testTheOfferLapsesOnceABreakOrResetHappened() {
        let offered = now.addingTimeInterval(-60)
        XCTAssertFalse(AwayPolicy.offerStillValid(offeredAt: offered, now: now, lastCycleReset: now.addingTimeInterval(-30)))
        XCTAssertTrue(AwayPolicy.offerStillValid(offeredAt: offered, now: now, lastCycleReset: now.addingTimeInterval(-90)))
    }

    // MARK: Skipping a live break

    func testHardcoreAllowsOnlyTheMenuBar() {
        let hard = Strictness.hardcore.policy
        XCTAssertTrue(hard.allowsLiveSkip(from: .menuBar, strictMode: false))
        XCTAssertFalse(hard.allowsLiveSkip(from: .breakScreen, strictMode: false))
        XCTAssertFalse(hard.allowsLiveSkip(from: .escape, strictMode: false))
        XCTAssertFalse(hard.allowsLiveSkip(from: .hotkey, strictMode: false))
        XCTAssertFalse(hard.allowsLiveSkip(from: .address, strictMode: false))
    }

    func testClassicAllowsEverySourceButEscapeInStrictMode() {
        let classic = Strictness.classic.policy
        for source in SkipSource.allCases {
            XCTAssertTrue(classic.allowsLiveSkip(from: source, strictMode: false), "\(source)")
        }
        XCTAssertFalse(classic.allowsLiveSkip(from: .escape, strictMode: true))
        XCTAssertTrue(classic.allowsLiveSkip(from: .menuBar, strictMode: true))
    }

    func testSourcesAreReadFromTheirLogNames() {
        XCTAssertEqual(SkipSource(logName: "esc"), .escape)
        XCTAssertEqual(SkipSource(logName: "hotkey"), .hotkey)
        XCTAssertEqual(SkipSource(logName: "url"), .address)
        XCTAssertEqual(SkipSource(logName: "break-overlay"), .breakScreen)
        XCTAssertEqual(SkipSource(logName: "ui"), .menuBar)
        XCTAssertEqual(SkipSource(logName: "status-pane"), .menuBar)
    }

    // MARK: Before Due actions

    func testABeforeDueActionEnteredLateRunsAtOnce() {
        XCTAssertEqual(BeforeDuePolicy.delay(offsetSeconds: 120, timeLeft: 10), 0)
        XCTAssertEqual(BeforeDuePolicy.delay(offsetSeconds: 120, timeLeft: 120), 0)
    }

    func testABeforeDueActionNeverWaitsPastItsMoment() {
        XCTAssertEqual(BeforeDuePolicy.delay(offsetSeconds: 60, timeLeft: 65), 5)
    }

    // MARK: Lightning

    func testLightningIsOneSmoothFlashWithoutFlicker() {
        let samples = stride(from: Float(0), to: LightningFlash.duration, by: 0.01).map {
            LightningFlash.intensity(age: $0, reduceMotion: false)
        }
        var peaks = 0
        for i in 1..<(samples.count - 1) where samples[i] > samples[i - 1] && samples[i] >= samples[i + 1] { peaks += 1 }
        XCTAssertEqual(peaks, 1, "one rise and one fall, never several flashes a second")
        XCTAssertLessThanOrEqual(samples.max() ?? 0, LightningFlash.peak)
        XCTAssertEqual(LightningFlash.intensity(age: LightningFlash.duration + 0.1, reduceMotion: false), 0)
    }

    func testReduceMotionTurnsLightningOff() {
        XCTAssertEqual(LightningFlash.intensity(age: 0.1, reduceMotion: true), 0)
    }
}
