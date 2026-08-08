import Foundation

extension ExperienceDraft {
    /// Fills blank, untouched fields from an analysis result.
    ///
    /// The two rules that make AI suggestions safe, both from docs/plan-phase-1-3.md §8:
    /// a field the user has edited is never overwritten, and a field that already holds
    /// a value is never replaced. Rating and feedback are never suggested at all —
    /// they are the user's alone.
    func applyingSuggestions(from analysis: FoodAnalysis) -> ExperienceDraft {
        var updated = self

        if !wasEdited(.foodName), foodName.isEmpty {
            if let topCandidate = analysis.foods.first {
                updated.foodName = topCandidate.name
                if updated.category == nil {
                    updated.category = topCandidate.category
                }
            }
        }

        if !wasEdited(.category), updated.category == nil {
            updated.category = analysis.foods.first?.category
        }

        if !wasEdited(.cuisine), updated.cuisine == nil {
            updated.cuisine = analysis.cuisine
        }

        if !wasEdited(.mealType), updated.mealType == nil {
            updated.mealType = analysis.mealType
        }

        if !wasEdited(.tags), updated.tags.isEmpty {
            updated.tags = analysis.tags
        }

        return updated
    }

    /// Fills the restaurant from the best nearby candidate, under the same rules.
    func applyingRestaurantSuggestion(_ name: String?) -> ExperienceDraft {
        guard let name, !name.isEmpty else {
            return self
        }
        guard !wasEdited(.restaurantName), restaurantName.isEmpty else {
            return self
        }

        var updated = self
        updated.restaurantName = name
        return updated
    }
}
