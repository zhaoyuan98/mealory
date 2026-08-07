import Foundation
import Testing
@testable import FoodMemory

struct MealTypeHeuristicTests {
    @Test(arguments: [
        (0, MealType.lateNight),
        (2 * 60, MealType.lateNight),
        (7 * 60, MealType.breakfast),
        (9 * 60 + 15, MealType.breakfast),
        (11 * 60, MealType.brunch),
        (12 * 60 + 30, MealType.lunch),
        (15 * 60, MealType.snack),
        (19 * 60, MealType.dinner),
        (22 * 60, MealType.lateNight),
        (23 * 60 + 59, MealType.lateNight),
    ])
    func inferredFromClock(minutes: Int, expected: MealType) {
        #expect(MealTypeHeuristic.inferredMealType(minutesSinceMidnight: minutes) == expected)
    }

    /// Boundaries are the only place this logic can be subtly wrong, so pin them.
    @Test(arguments: [
        (4 * 60 - 1, MealType.lateNight),
        (4 * 60, MealType.breakfast),
        (10 * 60 + 29, MealType.breakfast),
        (10 * 60 + 30, MealType.brunch),
        (11 * 60 + 29, MealType.brunch),
        (11 * 60 + 30, MealType.lunch),
        (14 * 60 + 29, MealType.lunch),
        (14 * 60 + 30, MealType.snack),
        (16 * 60 + 59, MealType.snack),
        (17 * 60, MealType.dinner),
        (21 * 60 + 29, MealType.dinner),
        (21 * 60 + 30, MealType.lateNight),
    ])
    func boundariesAreExact(minutes: Int, expected: MealType) {
        #expect(MealTypeHeuristic.inferredMealType(minutesSinceMidnight: minutes) == expected)
    }

    @Test func everyMinuteOfTheDayResolves() {
        for minutes in 0..<(24 * 60) {
            _ = MealTypeHeuristic.inferredMealType(minutesSinceMidnight: minutes)
        }
    }

    @Test func readsTheClockFromADate() throws {
        var calendar = Calendar(identifier: .gregorian)
        let timeZone = try #require(TimeZone(identifier: "UTC"))
        calendar.timeZone = timeZone

        var components = DateComponents()
        components.year = 2026
        components.month = 8
        components.day = 7
        components.hour = 19
        components.minute = 20
        let dinnerTime = try #require(calendar.date(from: components))

        #expect(MealTypeHeuristic.inferredMealType(at: dinnerTime, calendar: calendar) == .dinner)
    }
}
