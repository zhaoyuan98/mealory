import Foundation
import SwiftData

/// The only write path into the store.
///
/// Views read through `@Query` but never insert, mutate or delete directly, so the
/// invariants below — normalised keys, `updatedAt`, tag de-duplication, restaurant
/// resolution — exist in exactly one place. See docs/plan-phase-1-3.md §3.
@MainActor
struct ExperienceRepository {
    let context: ModelContext

    private var restaurants: RestaurantRepository {
        return RestaurantRepository(context: context)
    }

    func create(from draft: ExperienceDraft, now: Date = Date()) throws -> FoodExperience {
        let experience = FoodExperience(timestamp: draft.timestamp, createdAt: now, updatedAt: now)
        context.insert(experience)
        try apply(draft, to: experience, now: now)
        return experience
    }

    func update(_ experience: FoodExperience, from draft: ExperienceDraft, now: Date = Date()) throws {
        try apply(draft, to: experience, now: now)
        try restaurants.pruneOrphans()
        try context.save()
    }

    func delete(_ experience: FoodExperience) throws {
        context.delete(experience)
        // Save before pruning so the deleted meal no longer counts toward visitCount.
        try context.save()
        try restaurants.pruneOrphans()
        try context.save()
    }

    func experience(id: UUID) throws -> FoodExperience? {
        let descriptor = FetchDescriptor<FoodExperience>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    func allExperiences() throws -> [FoodExperience] {
        let descriptor = FetchDescriptor<FoodExperience>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func count() throws -> Int {
        return try context.fetchCount(FetchDescriptor<FoodExperience>())
    }

    /// Food names the user has recorded at a place, most recent first.
    ///
    /// This is the offline suggestion source from §9 — what you ate here before beats a
    /// general-purpose classifier that will answer "noodle soup".
    func recentFoodNames(at restaurant: Restaurant?, limit: Int = 5) -> [String] {
        guard let restaurant else {
            return []
        }
        let visits = (restaurant.experiences ?? []).sorted { first, second in
            return first.timestamp > second.timestamp
        }

        var seenKeys: Set<String> = []
        var names: [String] = []
        for visit in visits {
            let name = visit.foodName.trimmingCharacters(in: .whitespacesAndNewlines)
            if name.isEmpty {
                continue
            }
            let key = name.normalizedKey
            if seenKeys.contains(key) {
                continue
            }
            seenKeys.insert(key)
            names.append(name)
            if names.count >= limit {
                break
            }
        }
        return names
    }

    private func apply(_ draft: ExperienceDraft, to experience: FoodExperience, now: Date) throws {
        let trimmedName = draft.foodName.trimmingCharacters(in: .whitespacesAndNewlines)
        experience.timestamp = draft.timestamp
        experience.foodName = trimmedName
        experience.foodNameKey = trimmedName.normalizedKey
        experience.category = normalized(draft.category)
        experience.cuisine = normalized(draft.cuisine)
        experience.mealType = draft.mealType
        experience.rating = validated(draft.rating)
        experience.feedback = normalized(draft.feedback)
        experience.priceMinorUnits = draft.priceMinorUnits
        experience.currencyCode = draft.currencyCode
        experience.coordinate = draft.coordinate
        // The bytes are already written; a replaced or removed photo leaves its old file
        // behind for the launch sweep rather than risking a half-failed two-store delete.
        experience.photoFileName = draft.photoFileName
        experience.thumbnailData = draft.thumbnailData

        let tags = draft.tags.deduplicatedTags
        experience.tags = tags
        experience.tagsKey = tags.tagsKey

        experience.restaurant = try restaurants.findOrCreate(
            name: draft.restaurantName,
            coordinate: draft.coordinate,
            cuisine: normalized(draft.cuisine)
        )

        experience.updatedAt = now
        try context.save()
    }

    /// Blank text is stored as nil, so "absent" has one representation rather than two.
    private func normalized(_ value: String?) -> String? {
        guard let value else {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return nil
        }
        return trimmed
    }

    /// Ratings out of range are dropped rather than clamped — a 7 is a bug upstream,
    /// and silently storing 5 would hide it.
    private func validated(_ rating: Int?) -> Int? {
        guard let rating else {
            return nil
        }
        if (1...5).contains(rating) {
            return rating
        }
        return nil
    }
}
