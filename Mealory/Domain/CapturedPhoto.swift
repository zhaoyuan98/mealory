import Foundation

/// A photo as it arrives from the camera or the library, before the app has processed it.
struct CapturedPhoto: Hashable, Sendable {
    /// The original bytes, whatever format the source produced.
    let originalData: Data
    let metadata: PhotoMetadata
}

/// What the source image can tell us about itself.
///
/// Read before re-encoding and then discarded with the rest of the EXIF — photographing
/// lunch and logging it at midnight should record lunch, but the location has no business
/// living inside an image file when we already store it in a queryable column.
struct PhotoMetadata: Hashable, Sendable {
    let capturedAt: Date?
    let coordinate: Coordinate?

    static let none = PhotoMetadata(capturedAt: nil, coordinate: nil)
}

/// The result of storing a photo: a file on disk plus the small inline derivative.
struct StoredPhoto: Hashable, Sendable {
    let fileName: String
    let thumbnailData: Data
}
