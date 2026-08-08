import Foundation
import SwiftData

/// A place, kept as a real entity because it has identity, is revisited, and should
/// stay corrected once corrected. See docs/plan-phase-1-3.md §4.2.
@Model
final class Restaurant {
    var id: UUID = UUID()
    var name: String = ""
    var nameKey: String = ""
    var address: String?
    var latitude: Double?
    var longitude: Double?
    var cuisine: String?
    /// MapKit identifier, for re-resolving the place from Phase 5 onwards.
    var mapItemIdentifier: String?

    /// Nullify, never cascade: deleting a place must not delete the meals eaten there.
    @Relationship(deleteRule: .nullify, inverse: \FoodExperience.restaurant)
    var experiences: [FoodExperience]? = []

    init(id: UUID = UUID(), name: String = "") {
        self.id = id
        self.name = name
        self.nameKey = name.normalizedKey
    }

    var coordinate: Coordinate? {
        get {
            guard let latitude, let longitude else {
                return nil
            }
            return Coordinate(latitude: latitude, longitude: longitude)
        }
        set {
            latitude = newValue?.latitude
            longitude = newValue?.longitude
        }
    }

    // Derived rather than stored: a denormalised counter has to be invalidated on
    // every insert, edit, reassignment and delete, and one missed path leaves the
    // number silently wrong forever. See §4.5.

    var visitCount: Int {
        return experiences?.count ?? 0
    }

    var averageRating: Double? {
        let ratings = (experiences ?? []).compactMap { $0.rating }
        if ratings.isEmpty {
            return nil
        }
        let total = ratings.reduce(0, +)
        return Double(total) / Double(ratings.count)
    }
}
