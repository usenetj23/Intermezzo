import Foundation

/// Who owns the screens' gamma tables. While Light is off they belong to macOS or to another tool (f.lux, Lunar,
/// a calibration, BetterDisplay's software dimming): Intermezzo may restore them once, after its own tint, and
/// must not touch them again.
public enum GammaOwnership {
    public enum Action: Equatable, Sendable {
        case apply
        case restoreOnce
        case leaveAlone
    }

    /// `lightActive`: Light is on (and not paused) or a preview runs. `weTinted`: Intermezzo wrote a non-neutral
    /// table since the last restore.
    public static func action(lightActive: Bool, weTinted: Bool) -> Action {
        if lightActive { return .apply }
        return weTinted ? .restoreOnce : .leaveAlone
    }
}

/// Whether a list of displays gathered earlier still matches the screens attached now.
public enum DisplaySetPolicy {
    public static func needsRefresh(known: Set<UInt32>, active: Set<UInt32>) -> Bool {
        known.isEmpty || known != active
    }
}
