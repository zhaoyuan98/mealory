import Foundation
import Testing
@testable import Mealory

struct GeoDistanceTests {
    private let downtown = Coordinate(latitude: 49.2827, longitude: -123.1207)

    @Test func distanceToItselfIsZero() {
        #expect(downtown.distance(to: downtown) == 0)
    }

    /// One ten-thousandth of a degree of latitude is ~11 m anywhere on Earth.
    @Test func oneTenThousandthOfADegreeIsAboutElevenMetres() {
        let nearby = Coordinate(latitude: downtown.latitude + 0.0001, longitude: downtown.longitude)
        let distance = downtown.distance(to: nearby)

        #expect(distance > 10)
        #expect(distance < 12)
    }

    @Test func distanceIsSymmetric() {
        let other = Coordinate(latitude: 49.2635, longitude: -123.1000)
        let there = downtown.distance(to: other)
        let back = other.distance(to: downtown)

        #expect(abs(there - back) < 0.001)
    }

    /// Vancouver to Seattle is ~190 km; this pins the order of magnitude.
    @Test func longDistancesAreInTheRightBallpark() {
        let seattle = Coordinate(latitude: 47.6062, longitude: -122.3321)
        let distance = downtown.distance(to: seattle)

        #expect(distance > 180_000)
        #expect(distance < 200_000)
    }

    @Test func nearbyPointsCountAsTheSamePlaceAndDistantOnesDoNot() {
        let drifted = Coordinate(latitude: downtown.latitude + 0.0002, longitude: downtown.longitude)
        let acrossTown = Coordinate(latitude: 49.2200, longitude: -123.0500)

        #expect(downtown.isProbablySamePlace(as: drifted))
        #expect(!downtown.isProbablySamePlace(as: acrossTown))
    }

    @Test func handlesTheAntimeridian() {
        let west = Coordinate(latitude: 0, longitude: 179.999)
        let east = Coordinate(latitude: 0, longitude: -179.999)

        // ~222 m apart, not most of the way around the planet.
        #expect(west.distance(to: east) < 1000)
    }
}

struct PriceFormattingTests {
    @Test(arguments: [
        ("12.50", 1250),
        ("12", 1200),
        ("0.99", 99),
        ("$12.50", 1250),
        ("12,50", 1250),
        ("1,299.50", 129_950),
        ("1.299,50", 129_950),
        ("  18.5  ", 1850),
    ])
    func parsesWhateverTheUserTypes(input: String, expected: Int) {
        #expect(PriceFormatting.minorUnits(fromUserInput: input) == expected)
    }

    @Test(arguments: ["", "   ", "abc", "$"])
    func unparseableInputIsNilRatherThanZero(input: String) {
        #expect(PriceFormatting.minorUnits(fromUserInput: input) == nil)
    }

    @Test func roundsToTheNearestCent() {
        #expect(PriceFormatting.minorUnits(fromUserInput: "12.999") == 1300)
        #expect(PriceFormatting.minorUnits(fromUserInput: "12.994") == 1299)
    }

    @Test func roundTripsThroughTheEditableString() {
        #expect(PriceFormatting.userInput(fromMinorUnits: 1250) == "12.50")
        #expect(PriceFormatting.userInput(fromMinorUnits: 1200) == "12.00")
        #expect(PriceFormatting.userInput(fromMinorUnits: nil) == "")

        let reparsed = PriceFormatting.minorUnits(
            fromUserInput: PriceFormatting.userInput(fromMinorUnits: 1850)
        )
        #expect(reparsed == 1850)
    }

    @Test func noPriceHasNoDisplayString() {
        #expect(PriceFormatting.displayString(minorUnits: nil, currencyCode: "CAD") == nil)
    }
}

struct TagsTextTests {
    @Test func splitsOnCommasAndTrims() {
        #expect(TagsText.tags(fromUserInput: "ramen, spicy , broth") == ["ramen", "spicy", "broth"])
    }

    @Test func dropsBlanksAndDuplicates() {
        #expect(TagsText.tags(fromUserInput: "ramen, , ramen,  RAMEN ") == ["ramen"])
    }

    @Test(arguments: ["", "   ", ",", ", ,"])
    func nothingUsefulProducesNoTags(input: String) {
        #expect(TagsText.tags(fromUserInput: input).isEmpty)
    }

    @Test func roundTripsThroughTheEditableString() {
        let tags = ["ramen", "rich broth"]
        let text = TagsText.userInput(fromTags: tags)

        #expect(text == "ramen, rich broth")
        #expect(TagsText.tags(fromUserInput: text) == tags)
    }
}

struct DateFormattingTests {
    @Test func todayAndYesterdayAreNamedRatherThanDated() throws {
        let calendar = Calendar.current
        let now = Date()
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: now))

        #expect(DateFormatting.journalSectionTitle(for: now, relativeTo: now) == "Today")
        #expect(DateFormatting.journalSectionTitle(for: yesterday, relativeTo: now) == "Yesterday")
    }

    @Test func olderDaysGetADate() throws {
        let calendar = Calendar.current
        let now = Date()
        let lastWeek = try #require(calendar.date(byAdding: .day, value: -8, to: now))

        let title = DateFormatting.journalSectionTitle(for: lastWeek, relativeTo: now)

        #expect(title != "Today")
        #expect(title != "Yesterday")
        #expect(!title.isEmpty)
    }
}
