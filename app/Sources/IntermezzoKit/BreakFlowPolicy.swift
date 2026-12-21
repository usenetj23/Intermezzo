import Foundation

extension AwayPolicy {
    /// How long "count it as a break" may still be accepted after it was offered.
    public static let creditOfferLifetime: TimeInterval = 5 * 60

    /// Seconds without input that count as being away: never more than the time since the last break ended, so a
    /// break the person walked away for is not counted again as an absence.
    public static func effectiveIdle(idleSeconds: TimeInterval, now: Date, lastBreakEnd: Date?) -> TimeInterval {
        guard let lastBreakEnd else { return idleSeconds }
        return min(idleSeconds, max(0, now.timeIntervalSince(lastBreakEnd)))
    }

    /// The offer is about one absence: it lapses after a few minutes, or once a break or a cycle reset happened.
    public static func offerStillValid(offeredAt: Date, now: Date, lastCycleReset: Date?) -> Bool {
        guard now.timeIntervalSince(offeredAt) <= creditOfferLifetime else { return false }
        guard let lastCycleReset else { return true }
        return lastCycleReset < offeredAt
    }
}

/// Where a request to end a live break came from.
public enum SkipSource: String, CaseIterable, Sendable {
    /// The menu bar panel or Settings › Status: the way out the strict modes promise.
    case menuBar
    /// The Skip button on the break screen.
    case breakScreen
    /// Esc pressed twice.
    case escape
    /// The global shortcut.
    case hotkey
    /// `intermezzo://skip`, which any web page can open.
    case address

    /// The names the app logs as `source`.
    public init(logName: String) {
        switch logName {
        case "esc": self = .escape
        case "hotkey": self = .hotkey
        case "url": self = .address
        case "break-overlay": self = .breakScreen
        default: self = .menuBar
        }
    }
}

extension OverlayPolicy {
    /// Hardcore ends a break only from the menu bar ("Awaryjnie przerwę kończysz z paska menu"); strict mode takes
    /// away the double Esc.
    public func allowsLiveSkip(from source: SkipSource, strictMode: Bool) -> Bool {
        switch source {
        case .menuBar: return true
        case .breakScreen, .hotkey, .address: return showsSkip
        case .escape: return escapeSkips && !strictMode
        }
    }
}

public enum BeforeDuePolicy {
    /// Seconds to wait before a Before Due action runs, from the moment its window was entered: none when the moment
    /// has come or passed (a resume or a postpone can enter the window late).
    public static func delay(offsetSeconds: Int, timeLeft: TimeInterval) -> TimeInterval {
        max(0, timeLeft - TimeInterval(offsetSeconds))
    }
}

/// The storm's lightning: one soft flash, never a flicker (WCAG 2.3.1 allows at most three flashes a second), and
/// none at all with Reduce Motion.
public enum LightningFlash {
    public static let duration: Float = 0.7
    public static let peak: Float = 0.8
    private static let rise: Float = 0.08

    public static func intensity(age: Float, reduceMotion: Bool) -> Float {
        guard !reduceMotion, age >= 0, age < duration else { return 0 }
        let shape = age < rise ? age / rise : 1 - (age - rise) / (duration - rise)
        return peak * max(0, shape)
    }
}
