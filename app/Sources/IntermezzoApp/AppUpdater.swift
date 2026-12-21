import AppKit
import Combine
import IntermezzoKit
import Sparkle

/// Keys of the daily GitHub check that Sparkle replaced in 1.46 (read once for the migration, then removed).
private enum LegacyUpdateKeys {
    static let enabled = "updateCheckEnabled"
    static let all = [enabled, "updateLastCheck", "updateSkippedVersion", "updateNotifiedVersion"]
}

/// Updates through Sparkle: the appcast of the newest GitHub release, an EdDSA signature on the feed and on the disk image,
/// and the same Developer ID signature on the new app. Releases are notarised, but Sparkle does not check that itself. Off by default (Info.plist `SUEnableAutomaticChecks` = false);
/// "Check now" works in every mode.
@MainActor
final class AppUpdater: NSObject, ObservableObject {
    static let shared = AppUpdater()

    /// False in a build without a public key (development, forks): nothing is started and Settings says so.
    let isAvailable: Bool
    @Published private(set) var canCheck = false
    @Published private(set) var mode: UpdateMode = .off

    private var controller: SPUStandardUpdaterController?
    private var observations: [NSKeyValueObservation] = []

    private override init() {
        let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String
        isAvailable = Bundle.main.bundleURL.pathExtension == "app" && UpdateFeed.isConfigured(publicKey: key)
        super.init()
    }

    func start() {
        guard isAvailable, controller == nil else {
            if !isAvailable { Trace.log("updates: no EdDSA public key in this build, Sparkle not started") }
            return
        }
        let controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self,
                                                      userDriverDelegate: self)
        self.controller = controller
        let updater = controller.updater
        migrateLegacySetting(updater)
        do {
            try updater.start()
        } catch {
            Trace.log("updates: Sparkle did not start: \(error.localizedDescription)")
            return
        }
        observations = [
            updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] updater, _ in
                MainActor.assumeIsolated { self?.canCheck = updater.canCheckForUpdates }
            },
            updater.observe(\.automaticallyChecksForUpdates, options: [.initial, .new]) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.readMode() }
            },
            updater.observe(\.automaticallyDownloadsUpdates, options: [.initial, .new]) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.readMode() }
            },
        ]
    }

    func setMode(_ newMode: UpdateMode) {
        guard let updater = controller?.updater else { return }
        updater.automaticallyChecksForUpdates = newMode.checksAutomatically
        updater.automaticallyDownloadsUpdates = newMode.downloadsAutomatically
        readMode()
    }

    /// Sparkle's own window: the check, then the release notes, download and install, all with the person's consent.
    func checkNow() {
        NSApp.activate(ignoringOtherApps: true)
        controller?.checkForUpdates(nil)
    }

    private func readMode() {
        guard let updater = controller?.updater else { return }
        mode = UpdateMode(checks: updater.automaticallyChecksForUpdates,
                          downloads: updater.automaticallyDownloadsUpdates)
    }

    /// Someone who switched on the old daily check keeps being told about new versions, now through Sparkle.
    private func migrateLegacySetting(_ updater: SPUUpdater) {
        let defaults = UserDefaults.standard
        let legacy = defaults.object(forKey: LegacyUpdateKeys.enabled) as? Bool
        if let migrated = UpdateMode.migrated(legacyCheckEnabled: legacy) {
            updater.automaticallyChecksForUpdates = migrated.checksAutomatically
            updater.automaticallyDownloadsUpdates = migrated.downloadsAutomatically
            Trace.log("updates: the daily check of 1.45 became \(migrated.rawValue)")
        }
        LegacyUpdateKeys.all.forEach(defaults.removeObject(forKey:))
    }
}

extension AppUpdater: SPUUpdaterDelegate {
    nonisolated func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        Trace.log("updates: \(error.localizedDescription)")
    }
}

/// A menu bar app has no Dock icon to bounce: a scheduled check that finds a version shows a toast instead of
/// putting Sparkle's window over whatever the person is doing (Sparkle's "gentle reminders").
extension AppUpdater: SPUStandardUserDriverDelegate {
    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem,
                                                                         andInImmediateFocus immediateFocus: Bool) -> Bool {
        immediateFocus
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem,
                                                              state: SPUUserUpdateState) {
        guard !handleShowingUpdate else { return }
        let version = update.displayVersionString
        // In automatic mode Sparkle may have downloaded it already: then it says so instead of promising a preview.
        let isDownloaded = state.stage != .notDownloaded
        MainActor.assumeIsolated {
            ToastCenter.shared.show(
                title: L("Dostępna nowa wersja"),
                body: isDownloaded
                    ? L("Intermezzo %@ jest pobrane i zainstaluje się przy zamknięciu aplikacji.", version)
                    : L("Intermezzo %@ jest gotowe do instalacji. Zobaczysz zmiany, zanim cokolwiek zostanie pobrane.", version),
                symbol: "arrow.down.circle",
                actions: [ToastAction(title: "Pokaż szczegóły") { [weak self] in self?.checkNow() }])
        }
    }
}
