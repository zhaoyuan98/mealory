import Foundation

/// Stored as a raw string on the model so an unrecognised value from an analyzer
/// degrades to nil instead of failing to decode. See docs/plan-phase-1-3.md §4.6.
enum MealType: String, CaseIterable, Codable, Sendable {
    case breakfast
    case brunch
    case lunch
    case snack
    case dinner
    case lateNight

    var displayName: String {
        switch self {
        case .breakfast: return "Breakfast"
        case .brunch: return "Brunch"
        case .lunch: return "Lunch"
        case .snack: return "Snack"
        case .dinner: return "Dinner"
        case .lateNight: return "Late night"
        }
    }

    var systemImageName: String {
        switch self {
        case .breakfast: return "sunrise"
        case .brunch: return "sun.horizon"
        case .lunch: return "sun.max"
        case .snack: return "carrot"
        case .dinner: return "sunset"
        case .lateNight: return "moon.stars"
        }
    }
}
