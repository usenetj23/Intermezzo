import Foundation

/// How a break script is started. AppleScript goes to osascript. A file marked executable runs itself, so its
/// shebang counts (python, zsh) and a compiled binary works. Anything else is read by /bin/sh, as before.
public enum ScriptLaunch {
    public static func command(for path: String, isExecutable: Bool) -> (executable: String, arguments: [String]) {
        let lower = path.lowercased()
        if lower.hasSuffix(".scpt") || lower.hasSuffix(".applescript") || lower.hasSuffix(".scptd") {
            return ("/usr/bin/osascript", [path])
        }
        if isExecutable { return (path, []) }
        return ("/bin/sh", [path])
    }
}
