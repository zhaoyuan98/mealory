import Foundation

extension FoodExperience {
    /// The bridge from the store to everything else. Views render snapshots and, from
    /// Phase 6, aggregation consumes them — so no `@Model` object escapes into logic
    /// that needs to be testable without a container.
    var snapshot: ExperienceSnapshot {
        return ExperienceSnapshot(
            id: id,
            timestamp: timestamp,
            foodName: foodName,
            category: category,
            cuisine: cuisine,
            mealType: mealType,
            rating: rating,
            feedback: feedback,
            restaurantName: restaurant?.name,
            coordinate: coordinate,
            tags: tags,
            photoReference: photoFileName
        )
    }

    /// Seeds an edit form from the stored record.
    var draft: ExperienceDraft {
        return ExperienceDraft(
            timestamp: timestamp,
            foodName: foodName,
            category: category,
            cuisine: cuisine,
            mealType: mealType,
            rating: rating,
            feedback: feedback ?? "",
            restaurantName: restaurant?.name ?? "",
            coordinate: coordinate,
            tags: tags,
            priceMinorUnits: priceMinorUnits,
            currencyCode: currencyCode,
            photoFileName: photoFileName,
            thumbnailData: thumbnailData
        )
    }
}
