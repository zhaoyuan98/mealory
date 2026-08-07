import Foundation

/// A JPEG to be analysed.
///
/// A value type rather than `UIImage`: `UIImage` is not `Sendable`, so under Swift 6
/// it cannot cross into an actor or detached task without an escape hatch, and it
/// would drag UIKit into the domain layer. See docs/plan-phase-1-3.md §9.
struct FoodImage: Hashable, Sendable {
    let jpegData: Data
    let pixelWidth: Int
    let pixelHeight: Int
}

/// Everything known about a capture that is not in the pixels.
///
/// This carries most of the useful signal: the clock predicts meal type better than
/// any vision model, a nearby place named "Ichiran Ramen" gives away the cuisine, and
/// what you have eaten at this restaurant before beats a general-purpose classifier
/// that will answer "noodle soup".
struct AnalysisContext: Hashable, Sendable {
    let capturedAt: Date
    let coordinate: Coordinate?
    let nearbyPlaceNames: [String]
    let recentFoodNamesAtPlace: [String]

    init(
        capturedAt: Date,
        coordinate: Coordinate? = nil,
        nearbyPlaceNames: [String] = [],
        recentFoodNamesAtPlace: [String] = []
    ) {
        self.capturedAt = capturedAt
        self.coordinate = coordinate
        self.nearbyPlaceNames = nearbyPlaceNames
        self.recentFoodNamesAtPlace = recentFoodNamesAtPlace
    }
}

struct FoodCandidate: Hashable, Sendable, Identifiable {
    var id: String { return name }

    let name: String
    let category: String?
    let confidence: Double
}

struct FoodAnalysis: Hashable, Sendable {
    let foods: [FoodCandidate]
    let cuisine: String?
    let mealType: MealType?
    let tags: [String]
    let confidence: Double

    /// Which analyzer produced this, kept for provenance and debugging.
    let providerID: String

    static func empty(providerID: String) -> FoodAnalysis {
        return FoodAnalysis(
            foods: [],
            cuisine: nil,
            mealType: nil,
            tags: [],
            confidence: 0,
            providerID: providerID
        )
    }
}

enum FoodAnalyzerError: Error, Sendable {
    /// Drives the "you can enter the food manually" message required by spec §11.
    case unavailable(reason: String)
    case timedOut
    case invalidResponse
}

/// The seam between the app and whatever recognises food. No implementations until
/// Phase 4; nothing outside `Services/FoodAnalyzer` may depend on a concrete provider.
protocol FoodAnalyzer: Sendable {
    var providerID: String { get }
    var requiresNetwork: Bool { get }

    func analyze(_ image: FoodImage, context: AnalysisContext) async throws -> FoodAnalysis
}
