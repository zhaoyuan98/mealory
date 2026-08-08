import Foundation

/// The editable surface of a meal, and the single currency passed between the
/// capture flow, the edit form, the analyzer layer and the repository.
///
/// The capture screen holds a draft rather than a half-built SwiftData model, so
/// nothing touches the store until the user taps Save.
struct ExperienceDraft: Hashable, Sendable {
    var timestamp: Date
    var foodName: String
    var category: String?
    var cuisine: String?
    var mealType: MealType?
    var rating: Int?
    var feedback: String
    var restaurantName: String
    var coordinate: Coordinate?
    var tags: [String]

    /// Integer minor units — money is never a Double.
    var priceMinorUnits: Int?
    var currencyCode: String?

    /// Set once the photo store has written the file, so saving a draft never waits on
    /// image encoding. Nil means the meal has no photo, which is allowed.
    var photoFileName: String?
    var thumbnailData: Data?

    /// Fields the user has typed into. Late-arriving analyzer suggestions may only
    /// fill fields absent from this set, or analysis completing after an edit would
    /// silently overwrite the correction. See docs/plan-phase-1-3.md §8.
    var userEditedFields: Set<Field> = []

    enum Field: String, Hashable, Sendable, CaseIterable {
        case foodName
        case category
        case cuisine
        case mealType
        case restaurantName
        case tags
    }

    init(
        timestamp: Date,
        foodName: String = "",
        category: String? = nil,
        cuisine: String? = nil,
        mealType: MealType? = nil,
        rating: Int? = nil,
        feedback: String = "",
        restaurantName: String = "",
        coordinate: Coordinate? = nil,
        tags: [String] = [],
        priceMinorUnits: Int? = nil,
        currencyCode: String? = nil,
        photoFileName: String? = nil,
        thumbnailData: Data? = nil
    ) {
        self.timestamp = timestamp
        self.foodName = foodName
        self.category = category
        self.cuisine = cuisine
        self.mealType = mealType
        self.rating = rating
        self.feedback = feedback
        self.restaurantName = restaurantName
        self.coordinate = coordinate
        self.tags = tags
        self.priceMinorUnits = priceMinorUnits
        self.currencyCode = currencyCode
        self.photoFileName = photoFileName
        self.thumbnailData = thumbnailData
    }

    var hasPhoto: Bool {
        return photoFileName != nil
    }

    mutating func attach(_ photo: StoredPhoto) {
        photoFileName = photo.fileName
        thumbnailData = photo.thumbnailData
    }

    mutating func removePhoto() {
        photoFileName = nil
        thumbnailData = nil
    }

    /// A draft for a meal happening now, with the meal type already guessed from the
    /// clock so the confirm screen opens with one fewer blank field.
    static func new(at date: Date, calendar: Calendar = .current) -> ExperienceDraft {
        return ExperienceDraft(
            timestamp: date,
            mealType: MealTypeHeuristic.inferredMealType(at: date, calendar: calendar)
        )
    }

    mutating func markEdited(_ field: Field) {
        userEditedFields.insert(field)
    }

    func wasEdited(_ field: Field) -> Bool {
        return userEditedFields.contains(field)
    }
}
