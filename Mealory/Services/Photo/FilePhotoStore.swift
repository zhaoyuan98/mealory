import Foundation

/// Photos as app-owned files under Application Support, named by UUID.
///
/// Rejected alternative: keeping the asset in the user's Photo Library and storing a
/// `PHAsset.localIdentifier`. That identifier is not stable across devices or restores and
/// the user can delete the photo out from under the record — a dangling reference in what
/// is meant to be a ten-year archive. See docs/plan-phase-1-3.md §7.1.
actor FilePhotoStore: PhotoStore {
    static let shared = FilePhotoStore()

    private let directory: URL
    private let fileManager: FileManager

    init(directory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let directory {
            self.directory = directory
        } else {
            let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            let root = base ?? URL.temporaryDirectory
            self.directory = root.appending(path: "MealoryPhotos", directoryHint: .isDirectory)
        }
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

        try ensureDirectoryExists()
        let fileName = "\(UUID().uuidString).jpg"
        try displayData.write(to: url(for: fileName), options: .atomic)

        return StoredPhoto(fileName: fileName, thumbnailData: thumbnailData)
    }

    func loadDisplayImageData(fileName: String) async throws -> Data {
        let location = url(for: fileName)
        guard fileManager.fileExists(atPath: location.path) else {
            throw PhotoStoreError.notFound(fileName: fileName)
        }
        return try Data(contentsOf: location)
    }

    func delete(fileName: String) async throws {
        let location = url(for: fileName)
        guard fileManager.fileExists(atPath: location.path) else {
            return
        }
        try fileManager.removeItem(at: location)
    }

    /// Deleting a record and deleting its file are two stores in one operation, so it can
    /// half-fail on a crash. This sweep is the backstop that keeps that from growing into
    /// unbounded disk use.
    func removeOrphans(keeping knownFileNames: Set<String>) async throws -> Int {
        guard fileManager.fileExists(atPath: directory.path) else {
            return 0
        }
        let contents = try fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        )

        var removed = 0
        for file in contents {
            let name = file.lastPathComponent
            if knownFileNames.contains(name) {
                continue
            }
            try fileManager.removeItem(at: file)
            removed += 1
        }
        return removed
    }

    private func url(for fileName: String) -> URL {
        return directory.appending(path: fileName, directoryHint: .notDirectory)
    }

    private func ensureDirectoryExists() throws {
        if fileManager.fileExists(atPath: directory.path) {
            return
        }
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }
}
