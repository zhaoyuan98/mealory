import Foundation

/// M0 scaffolding. Deleted at M1 once the store is real; until then it also serves
/// SwiftUI Previews.
///
/// `photoAssetName` values intentionally have no matching asset, so `MealPhoto` shows
/// its placeholder. To see the journal with real photos, drop JPEGs into
/// `Assets.xcassets` named `sample-ramen`, `sample-tacos`, and so on.
enum SampleData {
    static let experiences: [ExperienceSnapshot] = [
        ExperienceSnapshot(
            id: UUID(),
            timestamp: hoursAgo(2),
            foodName: "Tonkotsu Ramen",
            category: "Noodles",
            cuisine: "Japanese",
            mealType: .dinner,
            rating: 5,
            feedback: "Broth was unbelievably rich. Ask for extra chashu next time.",
            restaurantName: "Ichiran Ramen",
            coordinate: Coordinate(latitude: 49.2827, longitude: -123.1207),
            tags: ["ramen", "rich broth", "worth the queue"],
            photoAssetName: "sample-ramen"
        ),
        ExperienceSnapshot(
            id: UUID(),
            timestamp: hoursAgo(8),
            foodName: "Avocado Toast",
            category: "Toast",
            cuisine: "Cafe",
            mealType: .breakfast,
            rating: 3,
            feedback: nil,
            restaurantName: "Nemesis Coffee",
            coordinate: nil,
            tags: ["quick"],
            photoAssetName: "sample-toast"
        ),
        // No rating, no restaurant — the fields must all be genuinely optional.
        ExperienceSnapshot(
            id: UUID(),
            timestamp: daysAgo(1, hour: 19),
            foodName: "Leftover pad thai",
            category: "Noodles",
            cuisine: "Thai",
            mealType: .dinner,
            rating: nil,
            feedback: nil,
            restaurantName: nil,
            coordinate: nil,
            tags: [],
            photoAssetName: nil
        ),
        ExperienceSnapshot(
            id: UUID(),
            timestamp: daysAgo(1, hour: 13),
            foodName: "Al Pastor Tacos",
            category: "Tacos",
            cuisine: "Mexican",
            mealType: .lunch,
            rating: 5,
            feedback: "Three was not enough.",
            restaurantName: "La Taqueria",
            coordinate: Coordinate(latitude: 49.2635, longitude: -123.1000),
            tags: ["tacos", "cheap", "go again"],
            photoAssetName: "sample-tacos"
        ),
        ExperienceSnapshot(
            id: UUID(),
            timestamp: daysAgo(4, hour: 20),
            foodName: "Margherita Pizza",
            category: "Pizza",
            cuisine: "Italian",
            mealType: .dinner,
            rating: 4,
            feedback: "Good char on the crust, a little under-salted.",
            restaurantName: "Via Tevere",
            coordinate: Coordinate(latitude: 49.2701, longitude: -123.0700),
            tags: ["pizza", "napoletana"],
            photoAssetName: "sample-pizza"
        ),
    ]

    private static func hoursAgo(_ hours: Int) -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .hour, value: -hours, to: Date()) ?? Date()
    }

    private static func daysAgo(_ days: Int, hour: Int) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return calendar.date(bySettingHour: hour, minute: 30, second: 0, of: day) ?? day
    }
}
