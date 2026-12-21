import Foundation

/// Optional working hours that differ by weekday (index 0 = Monday … 6 = Sunday);
/// days without an entry use the general window.
public struct WeekHours: Codable, Equatable {
    public struct Window: Codable, Equatable {
        public var start: Int
        public var end: Int
        public init(start: Int, end: Int) { self.start = start; self.end = end }

        /// Start and end at the same minute: no working time at all.
        public var isEmpty: Bool { start == end }
        /// A night shift: ends the next day (22:00–06:00).
        public var isOvernight: Bool { end < start }

        /// Minutes from midnight, end exclusive. An overnight window covers both its evening and its morning.
        public func contains(minute: Int) -> Bool {
            isOvernight ? minute >= start || minute < end : minute >= start && minute < end
        }
    }

    /// Whether `minute` of `day` (0 = Monday) is working time. The early hours after midnight belong to the shift that
    /// started the evening before, so they follow that day's working-day switch.
    public static func isWorkTime(minute: Int, day: Int, workDays mask: Int, window: (Int) -> Window) -> Bool {
        func isWorkDay(_ d: Int) -> Bool { mask & (1 << ((d % 7 + 7) % 7)) != 0 }
        let today = window(day)
        if !today.isOvernight {
            if isWorkDay(day), today.contains(minute: minute) { return true }
        } else if minute >= today.start, isWorkDay(day) {
            return true
        }
        let yesterday = (day + 6) % 7
        let previous = window(yesterday)
        return previous.isOvernight && minute < previous.end && isWorkDay(yesterday)
    }

    private var overrides: [Int: Window] = [:]

    public init() {}

    public func window(forDay day: Int, default fallback: Window) -> Window { overrides[day] ?? fallback }

    public func setting(_ window: Window, forDay day: Int) -> WeekHours {
        var next = self
        next.overrides[day] = window
        return next
    }

    public func clearing(day: Int) -> WeekHours {
        var next = self
        next.overrides[day] = nil
        return next
    }

    public func encoded() -> Data { (try? JSONEncoder().encode(self)) ?? Data() }

    public static func decode(_ data: Data?) -> WeekHours {
        data.flatMap { try? JSONDecoder().decode(WeekHours.self, from: $0) } ?? WeekHours()
    }
}

/// "Detect inactivity after N min": stored in seconds (`idleThresholdSeconds`), edited in whole minutes within the
/// settings catalog's range, the same in General, Advanced and for the assistant.
public enum IdleThreshold {
    public static let minuteRange = 1...15

    public static func minutes(fromSeconds seconds: Int) -> Int {
        let rounded = Int((Double(seconds) / 60).rounded(.up))
        return min(max(rounded, minuteRange.lowerBound), minuteRange.upperBound)
    }

    public static func seconds(fromMinutes minutes: Int) -> Int {
        min(max(minutes, minuteRange.lowerBound), minuteRange.upperBound) * 60
    }
}
