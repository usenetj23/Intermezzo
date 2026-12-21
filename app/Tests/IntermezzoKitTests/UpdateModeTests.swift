import XCTest
@testable import IntermezzoKit

final class UpdateModeTests: XCTestCase {
    func testEachModeMapsToSparkleSettings() {
        XCTAssertEqual(UpdateMode.off.checksAutomatically, false)
        XCTAssertEqual(UpdateMode.off.downloadsAutomatically, false)
        XCTAssertEqual(UpdateMode.notify.checksAutomatically, true)
        XCTAssertEqual(UpdateMode.notify.downloadsAutomatically, false)
        XCTAssertEqual(UpdateMode.install.checksAutomatically, true)
        XCTAssertEqual(UpdateMode.install.downloadsAutomatically, true)
    }

    func testSparkleSettingsMapBackToAMode() {
        XCTAssertEqual(UpdateMode(checks: false, downloads: false), .off)
        XCTAssertEqual(UpdateMode(checks: true, downloads: false), .notify)
        XCTAssertEqual(UpdateMode(checks: true, downloads: true), .install)
    }

    func testDownloadingWithoutCheckingCountsAsOff() {
        // Sparkle never downloads when it does not check, so the setting would only mislead.
        XCTAssertEqual(UpdateMode(checks: false, downloads: true), .off)
    }

    func testTheOldDailyCheckBecomesNotify() {
        XCTAssertEqual(UpdateMode.migrated(legacyCheckEnabled: true), .notify)
    }

    func testNothingToMigrateLeavesSparkleAlone() {
        XCTAssertNil(UpdateMode.migrated(legacyCheckEnabled: false))
        XCTAssertNil(UpdateMode.migrated(legacyCheckEnabled: nil))
    }

    func testTheFeedIsTheNewestPublishedReleaseOfThePublicRepository() {
        XCTAssertEqual(UpdateFeed.url.absoluteString,
                       "https://github.com/usenetj23/Intermezzo/releases/latest/download/appcast.xml")
    }

    func testAPublicKeyMustBeA32ByteEd25519Key() {
        let key = Data(repeating: 7, count: 32).base64EncodedString()
        XCTAssertTrue(UpdateFeed.isConfigured(publicKey: key))
        XCTAssertTrue(UpdateFeed.isConfigured(publicKey: " \(key)\n"))
        XCTAssertFalse(UpdateFeed.isConfigured(publicKey: nil))
        XCTAssertFalse(UpdateFeed.isConfigured(publicKey: ""))
        XCTAssertFalse(UpdateFeed.isConfigured(publicKey: "$(SPARKLE_PUBLIC_KEY)"))
        XCTAssertFalse(UpdateFeed.isConfigured(publicKey: Data(repeating: 7, count: 31).base64EncodedString()))
    }

    func testSparkleSettingsStayOnEachMac() {
        // Each Mac decides for itself whether it updates on its own.
        for key in ["SUEnableAutomaticChecks", "SUAutomaticallyUpdate", "SULastCheckTime", "SUSkippedVersion"] {
            XCTAssertFalse(SyncPolicy.isSynced(key: key), key)
        }
    }
}
