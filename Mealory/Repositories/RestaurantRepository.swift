import Foundation
import SwiftData

/// Restaurant identity, resolved in code because CloudKit forbids the
/// `@Attribute(.unique)` that would otherwise enforce it. See docs/plan-phase-1-3.md §4.4.
@MainActor
struct RestaurantRepository {
    let context: ModelContext

    /// Matches on normalised name, then on proximity when both sides have a coordinate.
    ///
    /// Same name and nearby is the same place; same name far away is a different branch
    /// and gets its own record. A name match with no coordinate on either side reuses
    /// the existing record, since there is nothing better to go on.
    func findOrCreate(
        name: String,
        coordinate: Coordinate? = nil,
        address: String? = nil,
        cuisine: String? = nil
    ) throws -> Restaurant? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            return nil
        }

        if let existing = try findMatch(nameKey: trimmedName.normalizedKey, coordinate: coordinate) {
            // Fill in anything the existing record is missing without overwriting it.
            if existing.coordinate == nil, let coordinate {
                existing.coordinate = coordinate
            }
            if existing.address == nil {
                existing.address = address
            }
            if existing.cuisine == nil {
                existing.cuisine = cuisine
            }
            return existing
        }

        let restaurant = Restaurant(name: trimmedName)
        restaurant.coordinate = coordinate
        restaurant.address = address
        restaurant.cuisine = cuisine
        context.insert(restaurant)
        return restaurant
    }

    func findMatch(nameKey: String, coordinate: Coordinate?) throws -> Restaurant? {
        let descriptor = FetchDescriptor<Restaurant>(
            predicate: #Predicate { $0.nameKey == nameKey }
        )
        let candidates = try context.fetch(descriptor)
        if candidates.isEmpty {
            return nil
        }

        guard let coordinate else {
            return candidates.first
        }

        var nearest: Restaurant?
        var nearestDistance = Double.greatestFiniteMagnitude
        for candidate in candidates {
            guard let candidateCoordinate = candidate.coordinate else {
                continue
            }
            let distance = coordinate.distance(to: candidateCoordinate)
            if distance < nearestDistance {
                nearestDistance = distance
                nearest = candidate
            }
        }

        if let nearest, nearestDistance <= Coordinate.samePlaceThresholdMetres {
            return nearest
        }

        // A same-named record with no coordinate at all is still the best guess.
        let withoutCoordinate = candidates.first { $0.coordinate == nil }
        return withoutCoordinate
    }

    func all() throws -> [Restaurant] {
        let descriptor = FetchDescriptor<Restaurant>(
            sortBy: [SortDescriptor(\.name)]
        )
        return try context.fetch(descriptor)
    }

    /// Nullifies the link on every meal eaten there rather than deleting the meals.
    func delete(_ restaurant: Restaurant) throws {
        for experience in restaurant.experiences ?? [] {
            experience.restaurant = nil
        }
        context.delete(restaurant)
        try context.save()
    }

    /// Restaurants only ever come into existence through a meal, so one with no meals
    /// left is dead weight that would otherwise pollute later dedupe lookups.
    func pruneOrphans() throws {
        for restaurant in try all() where restaurant.visitCount == 0 {
            context.delete(restaurant)
        }
    }
}
