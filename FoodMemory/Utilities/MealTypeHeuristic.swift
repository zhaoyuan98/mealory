import Foundation

/// Clock-based meal-type inference.
///
/// The time of day predicts meal type far better than image content does, so this
/// needs no model, no network and no permission — and it is the reason the app still
/// makes a useful guess with analysis switched off entirely.
enum MealTypeHeuristic {
    static func inferredMealType(at date: Date, calendar: Calendar = .current) -> MealType {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let hour = components.hour ?? 0
        let minute = components.minute ?? 0
        return inferredMealType(minutesSinceMidnight: hour * 60 + minute)
    }

    /// Split out from the `Date` version so the boundaries are testable without
    /// constructing dates in a time zone.
    static func inferredMealType(minutesSinceMidnight minutes: Int) -> MealType {
        if minutes < 4 * 60 {
            return .lateNight
        }
        if minutes < 10 * 60 + 30 {
            return .breakfast
        }
        if minutes < 11 * 60 + 30 {
            return .brunch
        }
        if minutes < 14 * 60 + 30 {
            return .lunch
        }
        if minutes < 17 * 60 {
            return .snack
        }
        if minutes < 21 * 60 + 30 {
            return .dinner
        }
        return .lateNight
    }
}
