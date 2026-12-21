import XCTest
@testable import IntermezzoKit

final class SettingsConsistencyTests: XCTestCase {
    private let allDays = 0b111_1111
    private func window(_ s: Int, _ e: Int) -> (Int) -> WeekHours.Window { { _ in .init(start: s, end: e) } }

    // MARK: Working hours past midnight

    func testADayShiftWorksAsBefore() {
        let w = window(8 * 60, 18 * 60)
        XCTAssertTrue(WeekHours.isWorkTime(minute: 9 * 60, day: 0, workDays: allDays, window: w))
        XCTAssertFalse(WeekHours.isWorkTime(minute: 18 * 60, day: 0, workDays: allDays, window: w))
        XCTAssertFalse(WeekHours.isWorkTime(minute: 9 * 60, day: 0, workDays: 0b111_1110, window: w), "Monday off")
    }

    func testANightShiftRunsPastMidnight() {
        let w = window(22 * 60, 6 * 60)
        XCTAssertTrue(WeekHours.isWorkTime(minute: 23 * 60, day: 0, workDays: allDays, window: w))
        XCTAssertTrue(WeekHours.isWorkTime(minute: 3 * 60, day: 1, workDays: allDays, window: w))
        XCTAssertFalse(WeekHours.isWorkTime(minute: 12 * 60, day: 1, workDays: allDays, window: w))
    }

    func testTheMorningAfterBelongsToTheShiftThatStartedTheEveningBefore() {
        let w = window(22 * 60, 6 * 60)
        let mondayToFriday = 0b001_1111
        // Saturday 03:00 ends Friday's shift; Monday 03:00 has no shift from Sunday.
        XCTAssertTrue(WeekHours.isWorkTime(minute: 3 * 60, day: 5, workDays: mondayToFriday, window: w))
        XCTAssertFalse(WeekHours.isWorkTime(minute: 3 * 60, day: 0, workDays: mondayToFriday, window: w))
        XCTAssertFalse(WeekHours.isWorkTime(minute: 23 * 60, day: 5, workDays: mondayToFriday, window: w))
    }

    func testEqualStartAndEndIsNeverWorkTime() {
        XCTAssertFalse(WeekHours.isWorkTime(minute: 8 * 60, day: 0, workDays: allDays, window: window(480, 480)))
        XCTAssertTrue(WeekHours.Window(start: 480, end: 480).isEmpty)
        XCTAssertTrue(WeekHours.Window(start: 1320, end: 360).isOvernight)
    }

    func testTheAssistantMaySetANightShiftButNotAnEmptyDay() {
        let night = SettingsAssistant.parse(
            #"{"changes":[{"key":"workStartMinutes","value":1320},{"key":"workEndMinutes","value":360}]}"#, current: [:])
        XCTAssertEqual(night.changes.count, 2)
        let empty = SettingsAssistant.parse(
            #"{"changes":[{"key":"workStartMinutes","value":600},{"key":"workEndMinutes","value":600}]}"#, current: [:])
        XCTAssertTrue(empty.changes.isEmpty)
    }

    // MARK: Idle threshold in whole minutes

    func testTheIdleThresholdIsEditedInWholeMinutesWithinTheCatalogRange() {
        XCTAssertEqual(IdleThreshold.minutes(fromSeconds: 60), 1)
        XCTAssertEqual(IdleThreshold.minutes(fromSeconds: 90), 2, "30 s steps from older versions round up")
        XCTAssertEqual(IdleThreshold.minutes(fromSeconds: 1), 1)
        XCTAssertEqual(IdleThreshold.minutes(fromSeconds: 5000), 15)
        XCTAssertEqual(IdleThreshold.seconds(fromMinutes: 4), 240)
        XCTAssertEqual(IdleThreshold.seconds(fromMinutes: 0), 60)
        XCTAssertEqual(IdleThreshold.minuteRange, 1...15)
    }
}
