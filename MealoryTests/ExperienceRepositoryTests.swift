import Foundation
import SwiftData
import Testing
@testable import Mealory

@MainActor
struct ExperienceRepositoryTests {
    private func makeRepository() throws -> ExperienceRepository {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        return ExperienceRepository(context: container.mainContext)
    }

    private var referenceDate: Date {
        return Date(timeIntervalSince1970: 1_770_000_000)
    }

    @Test func createPersistsTheDraft() throws {
        let repository = try makeRepository()
        var draft = ExperienceDraft(timestamp: referenceDate, foodName: "Tonkotsu Ramen")
        draft.cuisine = "Japanese"
        draft.rating = 5
        draft.restaurantName = "Ichiran"

        let created = try repository.create(from: draft, now: referenceDate)

        #expect(created.foodName == "Tonkotsu Ramen")
        #expect(created.cuisine == "Japanese")
        #expect(created.rating == 5)
        #expect(created.restaurant?.name == "Ichiran")
        #expect(try repository.count() == 1)
    }

    @Test func createDerivesTheGroupingKeys() throws {
        let repository = try makeRepository()
        var draft = ExperienceDraft(timestamp: referenceDate, foodName: "  Tonkotsu  RAMEN ")
        draft.tags = ["Ramen", "ramen", "Spicy"]

        let created = try repository.create(from: draft, now: referenceDate)

        #expect(created.foodName == "Tonkotsu  RAMEN")
        #expect(created.foodNameKey == "tonkotsu ramen")
        #expect(created.tags == ["Ramen", "Spicy"])
        #expect(created.tagsKey == "|ramen|spicy|")
    }

    @Test func blankTextIsStoredAsNilSoAbsentHasOneRepresentation() throws {
        let repository = try makeRepository()
        var draft = ExperienceDraft(timestamp: referenceDate, foodName: "Toast")
        draft.cuisine = "   "
        draft.category = ""
        draft.feedback = "  "

        let created = try repository.create(from: draft, now: referenceDate)

        #expect(created.cuisine == nil)
        #expect(created.category == nil)
        #expect(created.feedback == nil)
    }

    @Test func anEmptyRestaurantNameLeavesNoRestaurant() throws {
        let repository = try makeRepository()
        let draft = ExperienceDraft(timestamp: referenceDate, foodName: "Cereal", restaurantName: "  ")

        let created = try repository.create(from: draft, now: referenceDate)

        #expect(created.restaurant == nil)
    }

    @Test(arguments: [0, 6, -1, 99])
    func outOfRangeRatingsAreDroppedRatherThanClamped(rating: Int) throws {
        let repository = try makeRepository()
        var draft = ExperienceDraft(timestamp: referenceDate, foodName: "Toast")
        draft.rating = rating

        let created = try repository.create(from: draft, now: referenceDate)

        #expect(created.rating == nil)
    }

    @Test func updateChangesUpdatedAtButNotCreatedAt() throws {
        let repository = try makeRepository()
        let created = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Toast"),
            now: referenceDate
        )
        let originalCreatedAt = created.createdAt

        let laterDate = referenceDate.addingTimeInterval(3600)
        var edited = created.draft
        edited.foodName = "Avocado Toast"
        try repository.update(created, from: edited, now: laterDate)

        #expect(created.foodName == "Avocado Toast")
        #expect(created.createdAt == originalCreatedAt)
        #expect(created.updatedAt == laterDate)
    }

    @Test func roundTrippingThroughADraftPreservesEveryField() throws {
        let repository = try makeRepository()
        var draft = ExperienceDraft(timestamp: referenceDate, foodName: "Ramen")
        draft.category = "Noodles"
        draft.cuisine = "Japanese"
        draft.mealType = .dinner
        draft.rating = 4
        draft.feedback = "Good."
        draft.restaurantName = "Ichiran"
        draft.coordinate = Coordinate(latitude: 49.28, longitude: -123.12)
        draft.tags = ["ramen"]
        draft.priceMinorUnits = 1850
        draft.currencyCode = "CAD"

        let created = try repository.create(from: draft, now: referenceDate)
        let roundTripped = created.draft

        #expect(roundTripped.foodName == draft.foodName)
        #expect(roundTripped.category == draft.category)
        #expect(roundTripped.cuisine == draft.cuisine)
        #expect(roundTripped.mealType == draft.mealType)
        #expect(roundTripped.rating == draft.rating)
        #expect(roundTripped.feedback == draft.feedback)
        #expect(roundTripped.restaurantName == draft.restaurantName)
        #expect(roundTripped.coordinate == draft.coordinate)
        #expect(roundTripped.tags == draft.tags)
        #expect(roundTripped.priceMinorUnits == draft.priceMinorUnits)
        #expect(roundTripped.currencyCode == draft.currencyCode)
    }

    @Test func deleteRemovesOnlyThatMeal() throws {
        let repository = try makeRepository()
        let first = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Toast"),
            now: referenceDate
        )
        _ = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Ramen"),
            now: referenceDate
        )

        try repository.delete(first)

        #expect(try repository.count() == 1)
        #expect(try repository.allExperiences().first?.foodName == "Ramen")
    }

    /// Deleting a meal must not delete the restaurant out from under the other meals
    /// eaten there — the relationship nullifies, it never cascades.
    @Test func deletingOneMealKeepsARestaurantThatStillHasVisits() throws {
        let repository = try makeRepository()
        let first = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Margherita", restaurantName: "Via Tevere"),
            now: referenceDate
        )
        let second = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Diavola", restaurantName: "Via Tevere"),
            now: referenceDate
        )

        try repository.delete(first)

        #expect(second.restaurant?.name == "Via Tevere")
        #expect(second.restaurant?.visitCount == 1)
    }

    @Test func deletingTheLastMealAtAPlacePrunesThePlace() throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let repository = ExperienceRepository(context: container.mainContext)
        let restaurants = RestaurantRepository(context: container.mainContext)

        let only = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Toast", restaurantName: "Nemesis"),
            now: referenceDate
        )
        #expect(try restaurants.all().count == 1)

        try repository.delete(only)

        #expect(try restaurants.all().isEmpty)
    }

    @Test func recentFoodNamesAtAPlaceAreNewestFirstAndDeduplicated() throws {
        let repository = try makeRepository()
        var first = ExperienceDraft(timestamp: referenceDate, foodName: "Margherita", restaurantName: "Via Tevere")
        first.coordinate = Coordinate(latitude: 49.27, longitude: -123.07)
        _ = try repository.create(from: first, now: referenceDate)

        var second = first
        second.timestamp = referenceDate.addingTimeInterval(86_400)
        second.foodName = "Diavola"
        _ = try repository.create(from: second, now: second.timestamp)

        var third = first
        third.timestamp = referenceDate.addingTimeInterval(2 * 86_400)
        third.foodName = "margherita"
        let latest = try repository.create(from: third, now: third.timestamp)

        let names = repository.recentFoodNames(at: latest.restaurant)

        #expect(names == ["margherita", "Diavola"])
    }

    @Test func recentFoodNamesWithNoRestaurantIsEmpty() throws {
        let repository = try makeRepository()
        #expect(repository.recentFoodNames(at: nil).isEmpty)
    }

    @Test func mealTypeSurvivesAStoreRoundTrip() throws {
        let repository = try makeRepository()
        var draft = ExperienceDraft(timestamp: referenceDate, foodName: "Toast")
        draft.mealType = .brunch

        let created = try repository.create(from: draft, now: referenceDate)

        #expect(created.mealTypeRaw == "brunch")
        #expect(created.mealType == .brunch)
    }

    /// An unrecognised raw value must read back as nil rather than crashing, which is
    /// the whole reason enums are stored as strings.
    @Test func anUnknownStoredMealTypeReadsBackAsNil() throws {
        let repository = try makeRepository()
        let created = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Toast"),
            now: referenceDate
        )

        created.mealTypeRaw = "second-breakfast"

        #expect(created.mealType == nil)
    }

    @Test func snapshotCarriesTheRestaurantName() throws {
        let repository = try makeRepository()
        let created = try repository.create(
            from: ExperienceDraft(timestamp: referenceDate, foodName: "Ramen", restaurantName: "Ichiran"),
            now: referenceDate
        )

        #expect(created.snapshot.restaurantName == "Ichiran")
        #expect(created.snapshot.photoReference == nil)
    }
}
