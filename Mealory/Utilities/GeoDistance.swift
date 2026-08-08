import Foundation

extension Coordinate {
    /// Great-circle distance in metres.
    ///
    /// Hand-rolled rather than via `CLLocation.distance(from:)` so restaurant dedupe
    /// stays a pure function the tests can drive without CoreLocation.
    func distance(to other: Coordinate) -> Double {
        let earthRadiusMetres = 6_371_000.0

        let startLatitude = latitude * .pi / 180
        let endLatitude = other.latitude * .pi / 180
        let deltaLatitude = (other.latitude - latitude) * .pi / 180
        let deltaLongitude = (other.longitude - longitude) * .pi / 180

        let haversine = sin(deltaLatitude / 2) * sin(deltaLatitude / 2)
            + cos(startLatitude) * cos(endLatitude)
            * sin(deltaLongitude / 2) * sin(deltaLongitude / 2)

        let angle = 2 * atan2(sqrt(haversine), sqrt(1 - haversine))
        return earthRadiusMetres * angle
    }

    /// Two sightings of the same name this close are treated as one restaurant.
    /// Wide enough to absorb GPS drift indoors, tight enough to keep two branches
    /// on the same street apart.
    static let samePlaceThresholdMetres = 60.0

    func isProbablySamePlace(as other: Coordinate) -> Bool {
        return distance(to: other) <= Coordinate.samePlaceThresholdMetres
    }
}
