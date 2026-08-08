import Foundation

/// A read-only view of one meal.
///
/// Views render these and, from Phase 6, aggregation and scoring consume them too.
/// Keeping that logic on a value type rather than on the SwiftData model is what
/// lets it be tested with no `ModelContainer` at all — see docs/plan-phase-1-3.md §11.
struct ExperienceSnapshot: Identifiable, Hashable, Sendable {
    let id: UUID
    let timestamp: Date
    let foodName: String
    let category: String?
    let cuisine: String?
    let mealType: MealType?
    let rating: Int?
    let feedback: String?
    let restaurantName: String?
    let coordinate: Coordinate?
    let tags: [String]

    /// M0 debt: an asset-catalog name for the sample data. Becomes the photo store's
    /// file name at M3, at which point this type stops knowing about Assets.
    let photoAssetName: String?

    /// Meals can be saved without a name — nothing in the capture flow is mandatory.
    var displayName: String {
        let trimmed = foodName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Untitled meal"
        }
        return trimmed
    }

    var hasRating: Bool {
        return rating != nil
    }
}
