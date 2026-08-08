import Foundation

/// Sample meals as drafts, so the same fixtures feed Previews, the debug seeder and
/// the repository tests — one definition of "a plausible meal" rather than three.
///
/// The photo references intentionally have no matching asset, so `MealPhoto` shows its
/// placeholder. To see the journal with real photos, drop JPEGs into
/// `Assets.xcassets` named `sample-ramen`, `sample-toast`, `sample-tacos`, `sample-pizza`.
enum SampleData {
    static func drafts(now: Date = Date(), calendar: Calendar = .current) -> [ExperienceDraft] {
        return [
            ExperienceDraft(
                timestamp: offset(hours: -2, from: now, calendar: calendar),
                foodName: "Tonkotsu Ramen",
                category: "Noodles",
                cuisine: "Japanese",
                mealType: .dinner,
                rating: 5,
                feedback: "Broth was unbelievably rich. Ask for extra chashu next time.",
                restaurantName: "Ichiran Ramen",
                coordinate: Coordinate(latitude: 49.2827, longitude: -123.1207),
                tags: ["ramen", "rich broth", "worth the queue"],
                priceMinorUnits: 1850,
                currencyCode: "CAD"
            ),
            ExperienceDraft(
                timestamp: offset(hours: -8, from: now, calendar: calendar),
                foodName: "Avocado Toast",
                category: "Toast",
                cuisine: "Cafe",
                mealType: .breakfast,
                rating: 3,
                restaurantName: "Nemesis Coffee",
                tags: ["quick"],
                priceMinorUnits: 1400,
                currencyCode: "CAD"
            ),
            // No rating, no restaurant, no photo — every field is genuinely optional.
            ExperienceDraft(
                timestamp: dayBefore(1, hour: 19, from: now, calendar: calendar),
                foodName: "Leftover pad thai",
                category: "Noodles",
                cuisine: "Thai",
                mealType: .dinner
            ),
            ExperienceDraft(
                timestamp: dayBefore(1, hour: 13, from: now, calendar: calendar),
                foodName: "Al Pastor Tacos",
                category: "Tacos",
                cuisine: "Mexican",
                mealType: .lunch,
                rating: 5,
                feedback: "Three was not enough.",
                restaurantName: "La Taqueria",
                coordinate: Coordinate(latitude: 49.2635, longitude: -123.1000),
                tags: ["tacos", "cheap", "go again"],
                priceMinorUnits: 950,
                currencyCode: "CAD"
            ),
            ExperienceDraft(
                timestamp: dayBefore(4, hour: 20, from: now, calendar: calendar),
                foodName: "Margherita Pizza",
                category: "Pizza",
                cuisine: "Italian",
                mealType: .dinner,
                rating: 4,
                feedback: "Good char on the crust, a little under-salted.",
                restaurantName: "Via Tevere",
                coordinate: Coordinate(latitude: 49.2701, longitude: -123.0700),
                tags: ["pizza", "napoletana"],
                priceMinorUnits: 2200,
                currencyCode: "CAD"
            ),
            // Same restaurant as above, so dedupe has something to collapse.
            ExperienceDraft(
                timestamp: dayBefore(11, hour: 20, from: now, calendar: calendar),
                foodName: "Diavola Pizza",
                category: "Pizza",
                cuisine: "Italian",
                mealType: .dinner,
                rating: 5,
                restaurantName: "Via Tevere",
                coordinate: Coordinate(latitude: 49.2701, longitude: -123.0700),
                tags: ["pizza", "spicy"],
                priceMinorUnits: 2400,
                currencyCode: "CAD"
            ),
        ]
    }

    /// Snapshots for view Previews that need no store at all.
    static func snapshots(now: Date = Date()) -> [ExperienceSnapshot] {
        let references = ["sample-ramen", "sample-toast", nil, "sample-tacos", "sample-pizza", nil]
        var result: [ExperienceSnapshot] = []
        for (index, draft) in drafts(now: now).enumerated() {
            var reference: String?
            if index < references.count {
                reference = references[index]
            }
            result.append(
                ExperienceSnapshot(
                    id: UUID(),
                    timestamp: draft.timestamp,
                    foodName: draft.foodName,
                    category: draft.category,
                    cuisine: draft.cuisine,
                    mealType: draft.mealType,
                    rating: draft.rating,
                    feedback: draft.feedback,
                    restaurantName: draft.restaurantName,
                    coordinate: draft.coordinate,
                    tags: draft.tags,
                    photoReference: reference
                )
            )
        }
        return result
    }

    private static func offset(hours: Int, from date: Date, calendar: Calendar) -> Date {
        return calendar.date(byAdding: .hour, value: hours, to: date) ?? date
    }

    private static func dayBefore(
        _ days: Int,
        hour: Int,
        from date: Date,
        calendar: Calendar
    ) -> Date {
        let day = calendar.date(byAdding: .day, value: -days, to: date) ?? date
        return calendar.date(bySettingHour: hour, minute: 30, second: 0, of: day) ?? day
    }
}
