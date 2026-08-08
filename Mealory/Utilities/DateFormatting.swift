import Foundation

enum DateFormatting {
    /// Journal section headers read as "Today" / "Yesterday" where that is friendlier
    /// than a date, which is what makes the timeline feel like a diary.
    static func journalSectionTitle(
        for day: Date,
        relativeTo now: Date = Date(),
        calendar: Calendar = .current
    ) -> String {
        if calendar.isDateInToday(day) {
            return "Today"
        }
        if calendar.isDateInYesterday(day) {
            return "Yesterday"
        }

        let isThisYear = calendar.isDate(day, equalTo: now, toGranularity: .year)
        if isThisYear {
            return day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        }
        return day.formatted(.dateTime.month(.abbreviated).day().year())
    }

    static func timeOfDay(_ date: Date) -> String {
        return date.formatted(date: .omitted, time: .shortened)
    }

    static func fullTimestamp(_ date: Date) -> String {
        return date.formatted(date: .complete, time: .shortened)
    }
}
