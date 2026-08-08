import Foundation
import SwiftData
import Testing
@testable import Mealory

/// Dedupe stands in for the `@Attribute(.unique)` CloudKit will not allow, so it is
/// worth pinning down precisely.
@MainActor
struct RestaurantRepositoryTests {
    private func makeRepository() throws -> RestaurantRepository {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        return RestaurantRepository(context: container.mainContext)
    }

    private let downtown = Coordinate(latitude: 49.2827, longitude: -123.1207)

    @Test func firstSightingCreatesTheRecord() throws {
        let repository = try makeRepository()
        let created = try repository.findOrCreate(name: "Ichiran Ramen", coordinate: downtown)

        #expect(created?.name == "Ichiran Ramen")
        #expect(created?.nameKey == "ichiran ramen")
        #expect(try repository.all().count == 1)
    }

    @Test(arguments: ["Ichiran Ramen", "ichiran ramen", "  ICHIRAN   RAMEN  "])
    func nameVariantsCollapseToOneRecord(variant: String) throws {
        let repository = try makeRepository()
        let original = try repository.findOrCreate(name: "Ichiran Ramen", coordinate: downtown)
        let again = try repository.findOrCreate(name: variant, coordinate: downtown)

        #expect(original?.id == again?.id)
        #expect(try repository.all().count == 1)
    }

    @Test func nearbySightingsOfTheSameNameAreTheSamePlace() throws {
        let repository = try makeRepository()
        let original = try repository.findOrCreate(name: "Ichiran", coordinate: downtown)

        // ~30 m away: GPS drift indoors, not a different restaurant.
        let drifted = Coordinate(latitude: downtown.latitude + 0.00027, longitude: downtown.longitude)
        let again = try repository.findOrCreate(name: "Ichiran", coordinate: drifted)

        #expect(original?.id == again?.id)
        #expect(try repository.all().count == 1)
    }

    /// A chain with two branches must not be collapsed into one record, or the journal
    /// would claim you ate somewhere you have never been.
    @Test func aDistantSightingOfTheSameNameIsADifferentBranch() throws {
        let repository = try makeRepository()
        let original = try repository.findOrCreate(name: "Ichiran", coordinate: downtown)

        let acrossTown = Coordinate(latitude: 49.2200, longitude: -123.0500)
        let other = try repository.findOrCreate(name: "Ichiran", coordinate: acrossTown)

        #expect(original?.id != other?.id)
        #expect(try repository.all().count == 2)
    }

    @Test func withNoCoordinateOnEitherSideTheNameIsEnough() throws {
        let repository = try makeRepository()
        let original = try repository.findOrCreate(name: "Ichiran")
        let again = try repository.findOrCreate(name: "Ichiran")

        #expect(original?.id == again?.id)
    }

    /// A record created before location was available should be adopted and completed,
    /// not duplicated.
    @Test func aLaterCoordinateBackfillsAPlaceThatHadNone() throws {
        let repository = try makeRepository()
        let original = try repository.findOrCreate(name: "Ichiran")
        #expect(original?.coordinate == nil)

        let again = try repository.findOrCreate(name: "Ichiran", coordinate: downtown)

        #expect(original?.id == again?.id)
        #expect(again?.coordinate == downtown)
    }

    @Test func backfillDoesNotOverwriteDetailsAlreadyRecorded() throws {
        let repository = try makeRepository()
        let original = try repository.findOrCreate(
            name: "Ichiran",
            coordinate: downtown,
            address: "123 Real Street",
            cuisine: "Japanese"
        )

        _ = try repository.findOrCreate(
            name: "Ichiran",
            coordinate: downtown,
            address: "456 Wrong Street",
            cuisine: "Fusion"
        )

        #expect(original?.address == "123 Real Street")
        #expect(original?.cuisine == "Japanese")
    }

    @Test(arguments: ["", "   "])
    func blankNamesProduceNoRecord(name: String) throws {
        let repository = try makeRepository()
        #expect(try repository.findOrCreate(name: name) == nil)
        #expect(try repository.all().isEmpty)
    }

    @Test func deletingAPlaceKeepsTheMealsEatenThere() throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let experiences = ExperienceRepository(context: container.mainContext)
        let restaurants = RestaurantRepository(context: container.mainContext)

        let meal = try experiences.create(
            from: ExperienceDraft(
                timestamp: Date(timeIntervalSince1970: 1_770_000_000),
                foodName: "Ramen",
                restaurantName: "Ichiran"
            )
        )
        let place = try #require(meal.restaurant)

        try restaurants.delete(place)

        #expect(try experiences.count() == 1)
        #expect(meal.restaurant == nil)
    }

    @Test func aggregatesAreDerivedFromTheVisitsThemselves() throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let experiences = ExperienceRepository(context: container.mainContext)
        let referenceDate = Date(timeIntervalSince1970: 1_770_000_000)

        var draft = ExperienceDraft(timestamp: referenceDate, foodName: "Margherita", restaurantName: "Via Tevere")
        draft.rating = 4
        let first = try experiences.create(from: draft, now: referenceDate)

        draft.foodName = "Diavola"
        draft.rating = 5
        _ = try experiences.create(from: draft, now: referenceDate)

        // Unrated visits count as visits but must not drag the average toward zero.
        draft.foodName = "Marinara"
        draft.rating = nil
        _ = try experiences.create(from: draft, now: referenceDate)

        let place = try #require(first.restaurant)
        #expect(place.visitCount == 3)
        #expect(place.averageRating == 4.5)
    }

    @Test func averageRatingIsNilWhenNothingHasBeenRated() throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let experiences = ExperienceRepository(context: container.mainContext)

        let meal = try experiences.create(
            from: ExperienceDraft(
                timestamp: Date(timeIntervalSince1970: 1_770_000_000),
                foodName: "Toast",
                restaurantName: "Nemesis"
            )
        )

        #expect(meal.restaurant?.visitCount == 1)
        #expect(meal.restaurant?.averageRating == nil)
    }
}
