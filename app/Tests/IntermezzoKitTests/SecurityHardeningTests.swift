import XCTest
@testable import IntermezzoKit

/// Code that runs on this Mac comes only from this Mac; addresses a web page can open do only harmless things.
final class SecurityHardeningTests: XCTestCase {
    // MARK: Scripts and Shortcuts arriving through sync

    private func action(_ kind: BreakActionKind, path: String = "", shortcut: String = "", enabled: Bool = true,
                        id: UUID = UUID()) -> BreakActionItem {
        var item = BreakActionItem()
        item.id = id
        item.kind = kind
        item.scriptPath = path
        item.shortcutName = shortcut
        item.enabled = enabled
        return item
    }

    private func rule(_ kind: BreakRuleKind, text: String, enabled: Bool = true, id: UUID = UUID()) -> BreakRule {
        var r = BreakRule()
        r.id = id
        r.kind = kind
        r.text = text
        r.enabled = enabled
        return r
    }

    func testANewScriptActionFromAnotherMacArrivesOffAndWithoutItsPath() {
        let remote = [action(.script, path: "/Volumes/Share/Intermezzo Sync/evil.sh")]
        let result = SyncedCodeGuard.incomingActions(remote, local: [])
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].scriptPath, "")
        XCTAssertFalse(result[0].enabled)
    }

    func testANewShortcutActionFromAnotherMacArrivesOffAndWithoutItsName() {
        let result = SyncedCodeGuard.incomingActions([action(.runShortcut, shortcut: "Delete Files")], local: [])
        XCTAssertEqual(result[0].shortcutName, "")
        XCTAssertFalse(result[0].enabled)
    }

    func testAKnownScriptActionKeepsThisMacsPathAndSwitch() {
        let id = UUID()
        let local = [action(.script, path: "/Users/me/bin/dim.sh", enabled: true, id: id)]
        var remoteItem = action(.script, path: "/tmp/other.sh", enabled: false, id: id)
        remoteItem.offsetSeconds = 30
        let result = SyncedCodeGuard.incomingActions([remoteItem], local: local)
        XCTAssertEqual(result[0].scriptPath, "/Users/me/bin/dim.sh")
        XCTAssertTrue(result[0].enabled)
        XCTAssertEqual(result[0].offsetSeconds, 30, "everything but the code still follows the other Mac")
    }

    func testAnActionTurnedIntoAScriptElsewhereCountsAsNew() {
        let id = UUID()
        let local = [action(.notification, id: id)]
        let result = SyncedCodeGuard.incomingActions([action(.script, path: "/tmp/x.sh", id: id)], local: local)
        XCTAssertEqual(result[0].scriptPath, "")
        XCTAssertFalse(result[0].enabled)
    }

    func testActionsWithoutCodePassUnchanged() {
        let remote = [action(.notification, enabled: false), action(.playSound)]
        XCTAssertEqual(SyncedCodeGuard.incomingActions(remote, local: []), remote)
    }

    func testScriptRulesFollowTheSameRule() {
        let id = UUID()
        let local = [rule(.script, text: "/Users/me/rules/meeting.scpt", id: id)]
        let remote = [rule(.script, text: "/tmp/evil.scpt", enabled: false, id: id),
                      rule(.script, text: "/tmp/new.scpt"),
                      rule(.frontmostApp, text: "Keynote")]
        let result = SyncedCodeGuard.incomingRules(remote, local: local)
        XCTAssertEqual(result[0].text, "/Users/me/rules/meeting.scpt")
        XCTAssertTrue(result[0].enabled)
        XCTAssertEqual(result[1].text, "")
        XCTAssertFalse(result[1].enabled)
        XCTAssertEqual(result[2], remote[2])
    }

    func testTheStoredValuesAreGuardedByKey() throws {
        let remote = BreakActionStore.encode([action(.script, path: "/tmp/evil.sh")])!
        let guarded = SyncedCodeGuard.incomingValue(key: BreakActionStore.storageKey, remote: remote, local: nil)
        let items = try XCTUnwrap(BreakActionStore.decode(guarded as? Data))
        XCTAssertEqual(items[0].scriptPath, "")

        let other = SyncedCodeGuard.incomingValue(key: "cycleMinutes", remote: 45, local: 30)
        XCTAssertEqual(other as? Int, 45)
    }

    func testUnreadableIncomingCodeListsKeepThisMacsList() {
        let local = BreakActionStore.encode([action(.script, path: "/Users/me/a.sh")])!
        let guarded = SyncedCodeGuard.incomingValue(key: BreakActionStore.storageKey, remote: Data("junk".utf8),
                                                    local: local)
        XCTAssertEqual(guarded as? Data, local)
    }

    // MARK: Clocks of other Macs

    func testAChangeDatedInTheFutureCountsAsNow() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        let far = Date(timeIntervalSince1970: 32_503_680_000)   // year 3000
        XCTAssertEqual(SyncClock.trusted(far, now: now), now.addingTimeInterval(SyncClock.tolerance))
        let past = now.addingTimeInterval(-60)
        XCTAssertEqual(SyncClock.trusted(past, now: now), past)
    }

    // MARK: intermezzo:// addresses

    func testEveryAddressBelongsToAFamilyThatCanBeSwitchedOff() {
        for entry in AutomationCatalog.urls {
            let parts = entry.example.split(separator: "/").map(String.init)
            let command = AutomationURL.parse(host: parts.first, path: Array(parts.dropFirst()))
            XCTAssertNotNil(command?.family, entry.example)
        }
        XCTAssertEqual(AutomationCommand.startShort.family, AutomationCommand.startLong.family)
        XCTAssertEqual(AutomationCommand.awakeOn.family, AutomationCommand.awakeFor(minutes: 5).family)
    }

    func testASwitchedOffFamilyIsRefused() {
        let off: Set<String> = [AutomationCommand.reset.family]
        XCTAssertFalse(AutomationURLPolicy.isAllowed(.reset, disabled: off))
        XCTAssertTrue(AutomationURLPolicy.isAllowed(.pause, disabled: off))
    }

    func testAnAddressNeverRunsScriptsOrShortcuts() {
        XCTAssertFalse(AutomationURLPolicy.mayRun(.script))
        XCTAssertFalse(AutomationURLPolicy.mayRun(.runShortcut))
        XCTAssertTrue(AutomationURLPolicy.mayRun(.logDrink))
        XCTAssertTrue(AutomationURLPolicy.mayRun(.notification))
    }

    func testTheStateIsNotHandedToNetworkOrMessagingSchemes() {
        for scheme in ["smb", "afp", "nfs", "vnc", "ssh", "sftp", "telnet", "mailto", "sms", "tel", "facetime",
                       "http", "https", "file"] {
            let url = URL(string: "intermezzo://state?x-success=\(scheme)://attacker.example/x")!
            XCTAssertNil(AutomationURL.stateCallback(in: url), scheme)
        }
        let shortcuts = URL(string: "intermezzo://state?x-success=shortcuts://run-shortcut?name=Log")!
        XCTAssertNotNil(AutomationURL.stateCallback(in: shortcuts))
    }

    // MARK: Debug addresses

    func testDebugAddressesAreOffUnlessThisMacSwitchedThemOn() {
        XCTAssertFalse(DebugURLPolicy.isEnabled(nil))
        XCTAssertFalse(DebugURLPolicy.isEnabled(false))
        XCTAssertTrue(DebugURLPolicy.isEnabled(true))
        XCTAssertFalse(SyncPolicy.isSynced(key: DebugURLPolicy.enabledKey))
        XCTAssertFalse(SyncPolicy.isSynced(key: AutomationURLPolicy.disabledKey))
    }

    func testADerivedOutputNameIsCheckedAgain() {
        let root = FileManager.default.temporaryDirectory.path
        let base = URL(fileURLWithPath: root).appendingPathComponent("shot.png")
        let derived = DebugOutputPath.derived(base, suffix: "-0x0-1512")
        XCTAssertEqual(derived?.lastPathComponent, "shot-0x0-1512.png")
        XCTAssertNil(DebugOutputPath.derived(base, suffix: "/../../etc/x"))
    }

    // MARK: Diagnostics

    func testDiagnosticsCountVPNsWithoutNamingThem() {
        let scutil = """
        * (Connected)      1A VPN (com.wireguard.macos) "Hochland VPN"   [VPN:com.wireguard.macos]
        * (Disconnected)   2B VPN (com.cisco) "Home"   [VPN:com.cisco]
        """
        let summary = VPNList.anonymousSummary(fromScutil: scutil)
        XCTAssertFalse(summary.contains("Hochland"))
        XCTAssertFalse(summary.contains("Home"))
        XCTAssertEqual(summary, "2 VPN profiles: 1 connected, 1 disconnected")
        XCTAssertEqual(VPNList.anonymousSummary(fromScutil: ""), "no VPN connections")
    }
}
