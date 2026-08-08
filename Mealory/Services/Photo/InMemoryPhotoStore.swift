import Foundation

/// Tests and Previews. Encodes real derivatives so size assertions stay meaningful, but
/// never touches disk, so cases cannot leak state into each other.
actor InMemoryPhotoStore: PhotoStore {
    private var files: [String: Data] = [:]

    init() {}

    var storedFileNames: Set<String> {
        return Set(files.keys)
    }

    func save(_ photo: CapturedPhoto) async throws -> StoredPhoto {
        let displayData = try ImageProcessing.downsampledJPEGData(
            from: photo.originalData,
            maxPixelSize: PhotoDerivative.displayMaxPixelSize,
            quality: PhotoDerivative.displayQuality
        )
        let thumbnailData = try ImageProcessing.downsampledJPEGData(
            from: photo.originalData,
            maxPixelSize: PhotoDerivative.thumbnailMaxPixelSize,
            quality: PhotoDerivative.thumbnailQuality
        )

        let fileName = "\(UUID().uuidString).jpg"
        files[fileName] = displayData
        return StoredPhoto(fileName: fileName, thumbnailData: thumbnailData)
    }

    func loadDisplayImageData(fileName: String) async throws -> Data {
        guard let data = files[fileName] else {
            throw PhotoStoreError.notFound(fileName: fileName)
        }
        return data
    }

    func delete(fileName: String) async throws {
        files[fileName] = nil
    }

    func removeOrphans(keeping knownFileNames: Set<String>) async throws -> Int {
        let orphans = files.keys.filter { !knownFileNames.contains($0) }
        for orphan in orphans {
            files[orphan] = nil
        }
        return orphans.count
    }
}
