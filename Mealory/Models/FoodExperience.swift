import Foundation
import SwiftData

/// One occasion when the user ate something.
///
/// Every property is optional or has a default, there are no unique constraints, and
/// the relationship is optional with an inverse — the CloudKit rules from
/// docs/plan-phase-1-3.md §4.4, obeyed five phases before sync exists so that Phase 8
/// is not a migration of live personal data.
@Model
final class FoodExperience {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var foodName: String = ""
    /// Normalised grouping key. Stands in for a `Food` entity — see §4.2.
    var foodNameKey: String = ""
    var category: String?
    var cuisine: String?
    var mealTypeRaw: String?

    var rating: Int?
    var feedback: String?

    var priceMinorUnits: Int?
    var currencyCode: String?

    var latitude: Double?
    var longitude: Double?

    /// File name in the photo store. Populated from M3; nil means no photo.
    var photoFileName: String?
    /// Small inline derivative so the timeline needs no file I/O while scrolling.
    var thumbnailData: Data?

    var tags: [String] = []
    /// Tags joined as "|a|b|" so a store-level `contains` predicate is possible.
    var tagsKey: String = ""

    var restaurant: Restaurant?

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.timestamp = timestamp
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Unrecognised values degrade to nil rather than failing to decode — §4.6.
    var mealType: MealType? {
        get {
            guard let mealTypeRaw else {
                return nil
            }
            return MealType(rawValue: mealTypeRaw)
        }
        set {
            mealTypeRaw = newValue?.rawValue
        }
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
}
