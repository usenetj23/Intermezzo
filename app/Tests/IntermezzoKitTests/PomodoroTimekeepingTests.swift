import XCTest
@testable import IntermezzoKit

final class PomodoroTimekeepingTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_000_000)
    private func at(_ minutes: Double) -> Date { t0.addingTimeInterval(minutes * 60) }

    // MARK: Worked time, not wall-clock time

    func testAPauseIsNotBilled() {
        let ledger = PomodoroLedger()
            .starting(taskID: nil, minutes: 25, at: at(0))
            .pausing(at: at(10))
            .resuming(at: at(70))          // a one-hour meeting
            .completing(at: at(85))
        XCTAssertEqual(ledger.records.last?.actualSeconds, 25 * 60)
    }

    func testCompletingWhilePausedCountsUpToThePause() {
        let ledger = PomodoroLedger()
            .starting(taskID: nil, minutes: 25, at: at(0))
            .pausing(at: at(20))
            .completing(at: at(50))
        XCTAssertEqual(ledger.records.last?.actualSeconds, 20 * 60)
    }

    func testPausingTwiceOrResumingWithoutAPauseChangesNothing() {
        let started = PomodoroLedger().starting(taskID: nil, minutes: 25, at: at(0))
        XCTAssertEqual(started.resuming(at: at(5)), started)
        let paused = started.pausing(at: at(5))
        XCTAssertEqual(paused.pausing(at: at(9)), paused)
        XCTAssertTrue(paused.current?.isPaused == true)
    }

    func testOldRunsWithoutPauseDataStillLoad() throws {
        let json = #"{"current":{"taskTitle":"x","minutes":25,"startedAt":0}}"#
        let ledger = PomodoroLedger.decode(Data(json.utf8))
        XCTAssertEqual(ledger.current?.pausedSeconds, 0)
        XCTAssertNil(ledger.current?.pausedSince)
    }

    // MARK: A pomodoro interrupted by quitting

    func testARunLeftFromAnEarlierLaunchIsVoided() {
        let ledger = PomodoroLedger().starting(taskID: nil, minutes: 25, at: at(0))
        let next = ledger.voidingInterruptedRun(at: at(14 * 60))
        XCTAssertNil(next.current)
        XCTAssertEqual(next.voided.count, 1)
        XCTAssertTrue(next.records.isEmpty, "nothing is billed for the night")
    }

    func testNoRunMeansNothingToVoid() {
        XCTAssertEqual(PomodoroLedger().voidingInterruptedRun(at: at(1)), PomodoroLedger())
    }

    // MARK: Plan sync by task

    func testATaskAddedOnAnotherMacSurvivesAnUnrelatedNewerChange() {
        let base = PomodoroLedger().addingTask(title: "Shared", estimate: 2, at: at(0))
        let onA = base.addingTask(title: "Report", estimate: 1, at: at(10))
        let onB = base.recordingActivity(appSwitches: 1, activeSeconds: 15)      // touched later, plan unchanged
        let merged = onA.merged(with: onB, otherIsNewer: true)
        XCTAssertEqual(Set(merged.tasks.map(\.title)), ["Shared", "Report"])
    }

    func testTheLaterEditOfATaskWins() {
        let base = PomodoroLedger().addingTask(title: "Write", estimate: 2, at: at(0))
        let id = base.tasks[0].id
        let finishedOnA = base.finishingTask(id, at: at(10))
        let mergedOnB = base.merged(with: finishedOnA, otherIsNewer: false)
        XCTAssertTrue(mergedOnB.tasks[0].isFinished)
        let mergedOnA = finishedOnA.merged(with: base, otherIsNewer: true)
        XCTAssertTrue(mergedOnA.tasks[0].isFinished)
    }

    func testARemovedTaskStaysRemoved() {
        let base = PomodoroLedger().addingTask(title: "Old", estimate: 1, at: at(0))
        let removed = base.removingTask(base.tasks[0].id, at: at(5))
        XCTAssertTrue(removed.merged(with: base, otherIsNewer: true).tasks.isEmpty)
        XCTAssertTrue(base.merged(with: removed, otherIsNewer: false).tasks.isEmpty)
    }

    func testPomodorosDoneOnBothMacsAddUp() {
        let base = PomodoroLedger().addingTask(title: "Code", estimate: 4, at: at(0))
        let id = base.tasks[0].id
        let onA = base.starting(taskID: id, minutes: 25, at: at(1)).completing(at: at(26))
        let onB = base.starting(taskID: id, minutes: 25, at: at(30)).completing(at: at(55))
        let merged = onA.merged(with: onB, otherIsNewer: true)
        XCTAssertEqual(merged.tasks.first?.done, 2)
    }

    // MARK: History length

    func testAYearOfPomodorosIsKept() {
        XCTAssertGreaterThanOrEqual(PomodoroLedger.maxRecords, 8 * 260)
    }

    func testTrimmingTellsFromWhenTheHistoryIsComplete() {
        var ledger = PomodoroLedger()
        XCTAssertNil(ledger.historyStartsAt)
        for i in 0..<(PomodoroLedger.maxRecords + 3) {
            ledger = ledger.starting(taskID: nil, minutes: 25, at: at(Double(i) * 30))
                .completing(at: at(Double(i) * 30 + 25))
        }
        XCTAssertEqual(ledger.records.count, PomodoroLedger.maxRecords)
        XCTAssertEqual(ledger.historyStartsAt, ledger.records.first?.date)
    }

    // MARK: Keep awake during a focus session

    func testKeepAwakeHoldsOnlyWhileSomeoneWorks() {
        XCTAssertTrue(FocusAwakePolicy.holds(runActive: true, runPaused: false, idleSeconds: 30))
        XCTAssertFalse(FocusAwakePolicy.holds(runActive: false, runPaused: false, idleSeconds: 30))
        XCTAssertFalse(FocusAwakePolicy.holds(runActive: true, runPaused: true, idleSeconds: 30))
        XCTAssertFalse(FocusAwakePolicy.holds(runActive: true, runPaused: false,
                                              idleSeconds: FocusAwakePolicy.maxIdleSeconds + 1))
    }

    // MARK: CSV injection

    func testTypedTextCannotRunAsAFormula() {
        XCTAssertEqual(CSVCell.text("=HYPERLINK(\"http://x\")"), "'=HYPERLINK(\"http://x\")")
        XCTAssertEqual(CSVCell.text("+1"), "'+1")
        XCTAssertEqual(CSVCell.text("-cmd"), "'-cmd")
        XCTAssertEqual(CSVCell.text("@SUM(A1)"), "'@SUM(A1)")
        XCTAssertEqual(CSVCell.text("Raport Q4"), "Raport Q4")
        XCTAssertEqual(CSVCell.text(""), "")
    }

    func testThePomodoroExportNeutralisesATaskTitle() {
        let ledger = PomodoroLedger().addingTask(title: "=1+1", estimate: 1, at: at(0))
        let done = ledger.starting(taskID: ledger.tasks[0].id, minutes: 25, at: at(0)).completing(at: at(25))
        let csv = PomodoroCSV.make(records: done.records, projects: [], from: at(-1), to: at(60))
        XCTAssertTrue(csv.contains(",'=1+1,"), csv)
    }

    // MARK: Geofence

    func testOnlyAFreshUsableFixInsideTheRadiusMatches() {
        let now = at(100)
        XCTAssertTrue(GeofencePolicy.matches(distance: 50, horizontalAccuracy: 30, fixTakenAt: now, now: now, radius: 150))
        XCTAssertFalse(GeofencePolicy.matches(distance: 500, horizontalAccuracy: 30, fixTakenAt: now, now: now, radius: 150))
        XCTAssertFalse(GeofencePolicy.matches(distance: 50, horizontalAccuracy: -1, fixTakenAt: now, now: now, radius: 150))
        XCTAssertFalse(GeofencePolicy.matches(distance: 50, horizontalAccuracy: 30, fixTakenAt: at(80), now: now, radius: 150),
                       "a cached fix from 20 min ago")
    }

    func testAMatchGoesStaleWithoutNewFixes() {
        XCTAssertTrue(GeofencePolicy.isStale(fixTakenAt: nil, now: at(0)))
        XCTAssertFalse(GeofencePolicy.isStale(fixTakenAt: at(0), now: at(4)))
        XCTAssertTrue(GeofencePolicy.isStale(fixTakenAt: at(0), now: at(6)))
    }
}
