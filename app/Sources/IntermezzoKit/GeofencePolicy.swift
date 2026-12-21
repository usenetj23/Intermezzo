import Foundation

/// Whether a location fix puts the Mac inside the saved place. A missing, failed, stale or unusable fix says
/// nothing, and saying nothing must never count as being in the office (work log presence).
public enum GeofencePolicy {
    /// A fix older than this is history: after a lid-closed drive home, the office fix is about 5 min old at most
    /// before a new request (every 150 s) would have replaced it.
    public static let maxFixAge: TimeInterval = 5 * 60

    public static func matches(distance: Double, horizontalAccuracy: Double, fixTakenAt: Date, now: Date,
                               radius: Double) -> Bool {
        guard horizontalAccuracy >= 0, distance.isFinite, radius > 0 else { return false }
        return now.timeIntervalSince(fixTakenAt) <= maxFixAge && distance <= radius
    }

    public static func isStale(fixTakenAt: Date?, now: Date) -> Bool {
        guard let fixTakenAt else { return true }
        return now.timeIntervalSince(fixTakenAt) > maxFixAge
    }
}
