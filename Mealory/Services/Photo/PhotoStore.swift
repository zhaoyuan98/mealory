import Foundation

/// The seam between the app and wherever photo bytes actually live.
///
/// Exists so Phase 8 can change the backing store — CloudKit assets, or image data moved
/// into SwiftData — without touching a single call site. See docs/plan-phase-1-3.md §7.4.
protocol PhotoStore: Sendable {
    /// Writes the display derivative and returns its file name plus the thumbnail bytes.
    func save(_ photo: CapturedPhoto) async throws -> StoredPhoto

    func loadDisplayImageData(fileName: String) async throws -> Data

    func delete(fileName: String) async throws

    /// Deletes any stored photo no record points at, and returns how many went.
    func removeOrphans(keeping knownFileNames: Set<String>) async throws -> Int
}

enum PhotoStoreError: Error, Equatable {
    case unreadableImage
    case encodingFailed
    case notFound(fileName: String)
}

/// Derivative sizes, from docs/plan-phase-1-3.md §7.2.
///
/// The original capture is deliberately discarded: ten years of meals at full resolution
/// would roughly double an already large store for nothing the user would ever see.
enum PhotoDerivative {
    static let displayMaxPixelSize = 2048
    static let displayQuality = 0.8

    /// Small enough to sit inline in the store and sync cheaply, big enough for a card.
    static let thumbnailMaxPixelSize = 400
    static let thumbnailQuality = 0.7
}
