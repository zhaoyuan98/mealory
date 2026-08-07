import Foundation
import Testing
@testable import FoodMemory

/// These cover the rule that keeps spec §5's promise — "the user must always be able
/// to correct AI-generated information" — from being broken by a late-arriving result.
struct ExperienceDraftSuggestionTests {
    private let referenceDate = Date(timeIntervalSince1970: 1_770_000_000)

    private func analysis(
        foodName: String = "Tonkotsu Ramen",
        category: String? = "Noodles",
        cuisine: String? = "Japanese",
        mealType: MealType? = .dinner,
        tags: [String] = ["ramen", "broth"]
    ) -> FoodAnalysis {
        return FoodAnalysis(
            foods: [FoodCandidate(name: foodName, category: category, confidence: 0.8)],
            cuisine: cuisine,
            mealType: mealType,
            tags: tags,
            confidence: 0.8,
            providerID: "test"
        )
    }

    @Test func fillsEveryBlankFieldOnAnUntouchedDraft() {
        let draft = ExperienceDraft(timestamp: referenceDate)
        let filled = draft.applyingSuggestions(from: analysis())

        #expect(filled.foodName == "Tonkotsu Ramen")
        #expect(filled.category == "Noodles")
        #expect(filled.cuisine == "Japanese")
        #expect(filled.mealType == .dinner)
        #expect(filled.tags == ["ramen", "broth"])
    }

    @Test func neverOverwritesAFieldTheUserEdited() {
        var draft = ExperienceDraft(timestamp: referenceDate)
        draft.foodName = "Shoyu Ramen"
        draft.markEdited(.foodName)

        let filled = draft.applyingSuggestions(from: analysis())

        #expect(filled.foodName == "Shoyu Ramen")
    }

    /// The bug this exists to prevent: the user clears a field, analysis returns a
    /// moment later, and their deletion is silently undone.
    @Test func respectsAnEditThatClearedTheField() {
        var draft = ExperienceDraft(timestamp: referenceDate)
        draft.foodName = ""
        draft.markEdited(.foodName)

        let filled = draft.applyingSuggestions(from: analysis())

        #expect(filled.foodName == "")
    }

    @Test func leavesAlreadyPopulatedFieldsAlone() {
        var draft = ExperienceDraft(timestamp: referenceDate)
        draft.cuisine = "Korean"

        let filled = draft.applyingSuggestions(from: analysis())

        #expect(filled.cuisine == "Korean")
    }

    @Test func neverTouchesRatingOrFeedback() {
        var draft = ExperienceDraft(timestamp: referenceDate)
        draft.rating = 4
        draft.feedback = "Too salty."

        let filled = draft.applyingSuggestions(from: analysis())

        #expect(filled.rating == 4)
        #expect(filled.feedback == "Too salty.")
    }

    @Test func anEmptyAnalysisChangesNothing() {
        var draft = ExperienceDraft(timestamp: referenceDate)
        draft.foodName = "Ramen"
        draft.rating = 5

        let filled = draft.applyingSuggestions(from: .empty(providerID: "test"))

        #expect(filled == draft)
    }

    @Test func handlesAnAnalysisWithNoFoodCandidates() {
        let draft = ExperienceDraft(timestamp: referenceDate)
        let cuisineOnly = FoodAnalysis(
            foods: [],
            cuisine: "Japanese",
            mealType: nil,
            tags: [],
            confidence: 0.3,
            providerID: "test"
        )

        let filled = draft.applyingSuggestions(from: cuisineOnly)

        #expect(filled.foodName == "")
        #expect(filled.cuisine == "Japanese")
    }

    @Test func applyingTwiceIsStable() {
        let draft = ExperienceDraft(timestamp: referenceDate)
        let once = draft.applyingSuggestions(from: analysis())
        let twice = once.applyingSuggestions(from: analysis())

        #expect(once == twice)
    }
}

struct RestaurantSuggestionTests {
    private let referenceDate = Date(timeIntervalSince1970: 1_770_000_000)

    @Test func fillsABlankRestaurant() {
        let draft = ExperienceDraft(timestamp: referenceDate)
        #expect(draft.applyingRestaurantSuggestion("Ichiran").restaurantName == "Ichiran")
    }

    @Test func doesNotOverrideAUserCorrection() {
        var draft = ExperienceDraft(timestamp: referenceDate)
        draft.restaurantName = "Marutama"
        draft.markEdited(.restaurantName)

        #expect(draft.applyingRestaurantSuggestion("Ichiran").restaurantName == "Marutama")
    }

    /// Location or place lookup failing must leave the draft untouched, not blank it.
    @Test(arguments: [nil, ""])
    func missingCandidateIsANoOp(candidate: String?) {
        let draft = ExperienceDraft(timestamp: referenceDate)
        #expect(draft.applyingRestaurantSuggestion(candidate) == draft)
    }
}

struct ExperienceDraftTests {
    @Test func newDraftGuessesMealTypeFromTheClock() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))

        var components = DateComponents()
        components.year = 2026
        components.month = 8
        components.day = 7
        components.hour = 8
        components.minute = 0
        let breakfastTime = try #require(calendar.date(from: components))

        let draft = ExperienceDraft.new(at: breakfastTime, calendar: calendar)

        #expect(draft.mealType == .breakfast)
        #expect(draft.foodName.isEmpty)
        #expect(draft.rating == nil)
        #expect(draft.userEditedFields.isEmpty)
    }
}

struct ExperienceSnapshotTests {
    @Test func unnamedMealsGetAReadableFallback() {
        #expect(snapshot(named: "").displayName == "Untitled meal")
        #expect(snapshot(named: "   ").displayName == "Untitled meal")
        #expect(snapshot(named: "  Ramen  ").displayName == "Ramen")
    }

    private func snapshot(named name: String) -> ExperienceSnapshot {
        return ExperienceSnapshot(
            id: UUID(),
            timestamp: Date(timeIntervalSince1970: 0),
            foodName: name,
            category: nil,
            cuisine: nil,
            mealType: nil,
            rating: nil,
            feedback: nil,
            restaurantName: nil,
            coordinate: nil,
            tags: [],
            photoAssetName: nil
        )
    }
}
