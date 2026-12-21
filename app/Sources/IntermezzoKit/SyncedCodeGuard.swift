import Foundation

/// Code that runs on this Mac comes only from this Mac. Break Actions and Rules travel between Macs, but a script
/// path or a Shortcut name written by another Mac (or by anyone who can write to the shared folder) is never run:
/// a known item keeps this Mac's own script and switch, a new one arrives switched off with the script field empty.
public enum SyncedCodeGuard {
    public static func incomingActions(_ remote: [BreakActionItem], local: [BreakActionItem]) -> [BreakActionItem] {
        let mine = Dictionary(local.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return remote.map { item in
            guard item.kind.runsCode else { return item }
            var safe = item
            if let own = mine[item.id], own.kind == item.kind {
                safe.scriptPath = own.scriptPath
                safe.shortcutName = own.shortcutName
                safe.enabled = own.enabled
            } else {
                safe.scriptPath = ""
                safe.shortcutName = ""
                safe.enabled = false
            }
            return safe
        }
    }

    public static func incomingRules(_ remote: [BreakRule], local: [BreakRule]) -> [BreakRule] {
        let mine = Dictionary(local.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return remote.map { rule in
            guard rule.kind == .script else { return rule }
            var safe = rule
            if let own = mine[rule.id], own.kind == .script {
                safe.text = own.text
                safe.enabled = own.enabled
            } else {
                safe.text = ""
                safe.enabled = false
            }
            return safe
        }
    }

    /// The value to store for a synced `key`: the two lists that can hold code are guarded, everything else passes.
    /// An unreadable incoming list keeps this Mac's list.
    public static func incomingValue(key: String, remote: Any, local: Any?) -> Any {
        switch key {
        case BreakActionStore.storageKey:
            guard let items = BreakActionStore.decode(remote as? Data) else { return local ?? remote }
            let own = BreakActionStore.decode(local as? Data) ?? []
            return BreakActionStore.encode(incomingActions(items, local: own)) ?? (local ?? remote)
        case BreakRuleStore.storageKey:
            guard let rules = BreakRuleStore.decode(remote as? Data) else { return local ?? remote }
            let own = BreakRuleStore.decode(local as? Data) ?? []
            return BreakRuleStore.encode(incomingRules(rules, local: own)) ?? (local ?? remote)
        default:
            return remote
        }
    }
}

extension BreakActionKind {
    /// Runs something outside the app: a script file or one of the person's Shortcuts.
    public var runsCode: Bool { self == .script || self == .runShortcut }
}

/// Change times come from the clock of the Mac that wrote them. One set ahead (or a crafted file) must not pin a
/// setting forever, so a time in the future counts as "now" plus a small allowance for ordinary clock drift.
public enum SyncClock {
    public static let tolerance: TimeInterval = 5 * 60

    public static func trusted(_ date: Date, now: Date) -> Date {
        min(date, now.addingTimeInterval(tolerance))
    }
}
