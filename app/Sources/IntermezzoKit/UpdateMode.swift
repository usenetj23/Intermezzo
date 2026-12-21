import Foundation

/// How the app keeps itself up to date. Sparkle stores the two switches behind it
/// (`automaticallyChecksForUpdates`, `automaticallyDownloadsUpdates`); this is the one choice shown in Settings.
public enum UpdateMode: String, CaseIterable, Sendable {
    /// Nothing is checked unless the person clicks "Check now".
    case off
    /// A daily check; a new version is offered, never installed without a click.
    case notify
    /// A daily check; a new version is downloaded, verified and installed when the app quits.
    case install

    public init(checks: Bool, downloads: Bool) {
        switch (checks, downloads) {
        case (false, _): self = .off
        case (true, false): self = .notify
        case (true, true): self = .install
        }
    }

    public var checksAutomatically: Bool { self != .off }
    public var downloadsAutomatically: Bool { self == .install }

    /// What the daily GitHub check of 1.45 and older becomes: nil when it was never switched on, so Sparkle's own
    /// default (off, from Info.plist) stays.
    public static func migrated(legacyCheckEnabled: Bool?) -> UpdateMode? {
        legacyCheckEnabled == true ? .notify : nil
    }
}

/// Where updates come from and whether this build can verify them.
public enum UpdateFeed {
    /// The appcast attached to the newest published (not draft, not pre-release) release of the public repository.
    public static let url = URL(string: "https://github.com/usenetj23/Intermezzo/releases/latest/download/appcast.xml")!

    private static let ed25519KeyLength = 32

    /// True when Info.plist carries a real EdDSA public key. Without one Sparkle refuses every update, so the app
    /// does not start it at all (a development build, a fork).
    public static func isConfigured(publicKey: String?) -> Bool {
        guard let text = publicKey?.trimmingCharacters(in: .whitespacesAndNewlines),
              let key = Data(base64Encoded: text) else { return false }
        return key.count == ed25519KeyLength
    }
}
