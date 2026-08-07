import Foundation

/// Deliberately independent of CoreLocation so the domain layer stays free of
/// framework imports and testable without a location provider.
struct Coordinate: Hashable, Codable, Sendable {
    var latitude: Double
    var longitude: Double

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}
