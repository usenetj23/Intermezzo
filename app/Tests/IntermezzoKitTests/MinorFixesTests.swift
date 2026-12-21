import XCTest
@testable import IntermezzoKit

final class MinorFixesTests: XCTestCase {
    // MARK: Fixed times on the days the clocks change

    private var warsaw: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        warsaw.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    func testAFixedTimeKeepsItsClockTimeWhenSummerTimeStarts() {
        let day = date(2026, 3, 29, 9, 0)   // clocks go forward at 02:00
        let t = ReminderSchedule.clockTime(12 * 60 + 30, on: day, calendar: warsaw)
        XCTAssertEqual(warsaw.component(.hour, from: t), 12)
        XCTAssertEqual(warsaw.component(.minute, from: t), 30)
    }

    func testAFixedTimeKeepsItsClockTimeWhenSummerTimeEnds() {
        let day = date(2026, 10, 25, 9, 0)  // clocks go back at 03:00
        let t = ReminderSchedule.clockTime(12 * 60 + 30, on: day, calendar: warsaw)
        XCTAssertEqual(warsaw.component(.hour, from: t), 12)
    }

    func testOutOfRangeMinutesAreClamped() {
        let day = date(2026, 6, 1, 9, 0)
        XCTAssertEqual(warsaw.component(.hour, from: ReminderSchedule.clockTime(5000, on: day, calendar: warsaw)), 23)
        XCTAssertEqual(warsaw.component(.hour, from: ReminderSchedule.clockTime(-5, on: day, calendar: warsaw)), 0)
    }

    // MARK: VPN names

    func testAVPNMatchesOnlyWhenItsNameContainsTheTypedText() {
        XCTAssertTrue(VPNNameMatch.matches(live: "Firma VPN (IKEv2)", pattern: "firma vpn"))
        XCTAssertFalse(VPNNameMatch.matches(live: "Home", pattern: "Homeoffice VPN"))
        XCTAssertFalse(VPNNameMatch.matches(live: "?", pattern: "?"))
        XCTAssertFalse(VPNNameMatch.matches(live: "Firma", pattern: "  "))
    }
}

final class ScriptLaunchTests: XCTestCase {
    func testAppleScriptGoesToOsascript() {
        XCTAssertEqual(ScriptLaunch.command(for: "/x/a.SCPT", isExecutable: true).executable, "/usr/bin/osascript")
    }

    func testAnExecutableFileRunsItself() {
        let c = ScriptLaunch.command(for: "/x/tool.py", isExecutable: true)
        XCTAssertEqual(c.executable, "/x/tool.py")
        XCTAssertTrue(c.arguments.isEmpty)
    }

    func testAPlainFileIsReadByTheShell() {
        let c = ScriptLaunch.command(for: "/x/run.sh", isExecutable: false)
        XCTAssertEqual(c.executable, "/bin/sh")
        XCTAssertEqual(c.arguments, ["/x/run.sh"])
    }
}

final class WorkDayTimesTests: XCTestCase {
    private let cal = Calendar(identifier: .gregorian)
    private func at(_ h: Int, _ m: Int = 0, day: Int = 1) -> Date {
        cal.date(from: DateComponents(timeZone: TimeZone(identifier: "UTC"), year: 2026, month: 12, day: day, hour: h, minute: m))!
    }

    func testAnEndBeforeTheStartIsTheNextMorning() {
        XCTAssertEqual(WorkDayTimes.end(start: at(22), end: at(6), calendar: cal), at(6, day: 2))
        XCTAssertTrue(WorkDayTimes.isValid(start: at(22), end: at(6), calendar: cal))
    }

    func testANormalIntervalIsUnchanged() {
        XCTAssertEqual(WorkDayTimes.end(start: at(8), end: at(16), calendar: cal), at(16))
    }

    func testTheSameStartAndEndIsNoInterval() {
        XCTAssertFalse(WorkDayTimes.isValid(start: at(8), end: at(8), calendar: cal))
    }
}
