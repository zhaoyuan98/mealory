import Foundation
import Testing
@testable import Mealory

struct ExifDateTests {
    private var utc: TimeZone {
        return TimeZone(identifier: "UTC") ?? .gmt
    }

    @Test func parsesTheExifDateFormat() throws {
        let parsed = try #require(
            ExifMetadata.date(fromExifString: "2026:08:07 19:20:00", timeZone: utc)
        )

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: parsed)

        #expect(components.year == 2026)
        #expect(components.month == 8)
        #expect(components.day == 7)
        #expect(components.hour == 19)
        #expect(components.minute == 20)
    }

    /// EXIF dates carry no time zone, so they are read as local time — the photographer's
    /// clock is the thing the journal should show.
    @Test func readsTheStringAsLocalTime() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let asUTC = try #require(ExifMetadata.date(fromExifString: "2026:08:07 12:00:00", timeZone: utc))
        let asTokyo = try #require(ExifMetadata.date(fromExifString: "2026:08:07 12:00:00", timeZone: tokyo))

        #expect(asUTC != asTokyo)
        #expect(asUTC.timeIntervalSince(asTokyo) == 9 * 3600)
    }

    @Test(arguments: ["", "not a date", "2026-08-07 19:20:00", "2026:08:07"])
    func rejectsAnythingElse(input: String) {
        #expect(ExifMetadata.date(fromExifString: input, timeZone: utc) == nil)
    }

    @Test func aDateOnlyPhotoIsBetterThanNothingIsNotAssumed() {
        // "2026:08:07" alone does not parse, so the app falls back to the clock rather than
        // recording midnight as the meal time.
        #expect(ExifMetadata.date(fromExifString: "2026:08:07", timeZone: utc) == nil)
    }
}

struct ExifCoordinateTests {
    @Test func appliesTheHemisphereReferences() {
        let northWest = ExifMetadata.coordinate(
            latitude: 49.2827,
            latitudeRef: "N",
            longitude: 123.1207,
            longitudeRef: "W"
        )

        #expect(northWest == Coordinate(latitude: 49.2827, longitude: -123.1207))
    }

    @Test func handlesTheSouthernAndEasternHemispheres() {
        let southEast = ExifMetadata.coordinate(
            latitude: 33.8688,
            latitudeRef: "S",
            longitude: 151.2093,
            longitudeRef: "E"
        )

        #expect(southEast == Coordinate(latitude: -33.8688, longitude: 151.2093))
    }

    @Test func acceptsLowercaseReferences() {
        #expect(
            ExifMetadata.coordinate(latitude: 10, latitudeRef: "s", longitude: 20, longitudeRef: "w")
                == Coordinate(latitude: -10, longitude: -20)
        )
    }

    /// Guessing a hemisphere would put the meal on the wrong side of the planet, which is
    /// worse than having no location at all.
    @Test(arguments: [nil, "", "X", "North"])
    func aMissingOrUnexpectedReferenceMeansNoLocation(reference: String?) {
        #expect(
            ExifMetadata.coordinate(
                latitude: 49.2827,
                latitudeRef: reference,
                longitude: 123.1207,
                longitudeRef: "W"
            ) == nil
        )
    }

    @Test func missingMagnitudesMeanNoLocation() {
        #expect(
            ExifMetadata.coordinate(latitude: nil, latitudeRef: "N", longitude: 123, longitudeRef: "W") == nil
        )
        #expect(
            ExifMetadata.coordinate(latitude: 49, latitudeRef: "N", longitude: nil, longitudeRef: "W") == nil
        )
    }

    @Test func rejectsOutOfRangeValues() {
        #expect(
            ExifMetadata.coordinate(latitude: 91, latitudeRef: "N", longitude: 0, longitudeRef: "E") == nil
        )
        #expect(
            ExifMetadata.coordinate(latitude: 0, latitudeRef: "N", longitude: 181, longitudeRef: "E") == nil
        )
    }

    /// Null Island is a missing fix, never a restaurant.
    @Test func rejectsTheNullIslandCoordinate() {
        #expect(
            ExifMetadata.coordinate(latitude: 0, latitudeRef: "N", longitude: 0, longitudeRef: "E") == nil
        )
    }

    @Test func imagesWithoutMetadataYieldNothing() throws {
        let plain = try TestImage.jpeg(width: 100, height: 100)
        let metadata = ExifMetadata.metadata(from: plain)

        #expect(metadata.capturedAt == nil)
        #expect(metadata.coordinate == nil)
    }

    @Test func garbageDataYieldsNothing() {
        #expect(ExifMetadata.metadata(from: Data([0x01, 0x02])) == .none)
    }
}
