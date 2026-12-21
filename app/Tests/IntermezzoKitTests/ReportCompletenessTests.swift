import XCTest
@testable import IntermezzoKit

final class ReportCompletenessTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    func testAFullHistoryIsComplete() {
        XCTAssertNil(ReportCompleteness.incompleteBefore(historyStartsAt: nil, periodStart: t0))
    }

    func testAPeriodAfterTheTrimIsComplete() {
        XCTAssertNil(ReportCompleteness.incompleteBefore(historyStartsAt: t0, periodStart: t0.addingTimeInterval(60)))
        XCTAssertNil(ReportCompleteness.incompleteBefore(historyStartsAt: t0, periodStart: t0))
    }

    func testAPeriodReachingBackBeforeTheTrimIsIncomplete() {
        XCTAssertEqual(ReportCompleteness.incompleteBefore(historyStartsAt: t0, periodStart: t0.addingTimeInterval(-86400)), t0)
    }

    func testTheLedgerTellsTheReportWhenItWasTrimmed() {
        var ledger = PomodoroLedger()
        for i in 0..<(PomodoroLedger.maxRecords + 1) {
            let start = t0.addingTimeInterval(Double(i) * 1800)
            ledger = ledger.starting(taskID: nil, minutes: 25, at: start).completing(at: start.addingTimeInterval(1500))
        }
        XCTAssertNotNil(ReportCompleteness.incompleteBefore(historyStartsAt: ledger.historyStartsAt, periodStart: t0))
    }
}
