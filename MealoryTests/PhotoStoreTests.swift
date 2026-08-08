import Foundation
import SwiftData
import Testing
@testable import Mealory

struct FilePhotoStoreTests {
    /// Each case gets its own directory so nothing leaks between them, and nothing lands in
    /// the real Application Support folder.
    private func makeStore() -> (store: FilePhotoStore, directory: URL) {
        let directory = URL.temporaryDirectory
            .appending(path: "MealoryTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        return (FilePhotoStore(directory: directory), directory)
    }

    private func cleanUp(_ directory: URL) {
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func savingWritesADisplayFileAndReturnsAThumbnail() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        let stored = try await store.save(try TestImage.captured(width: 3000, height: 2000))

        #expect(stored.fileName.hasSuffix(".jpg"))
        #expect(!stored.thumbnailData.isEmpty)

        let loaded = try await store.loadDisplayImageData(fileName: stored.fileName)
        #expect(!loaded.isEmpty)
    }

    @Test func derivativesComeBackAtTheConfiguredSizes() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        let stored = try await store.save(try TestImage.captured(width: 3000, height: 2000))
        let displayData = try await store.loadDisplayImageData(fileName: stored.fileName)

        let displaySize = try #require(ImageProcessing.pixelSize(of: displayData))
        let thumbnailSize = try #require(ImageProcessing.pixelSize(of: stored.thumbnailData))

        #expect(max(displaySize.width, displaySize.height)
            == CGFloat(PhotoDerivative.displayMaxPixelSize))
        #expect(max(thumbnailSize.width, thumbnailSize.height)
            == CGFloat(PhotoDerivative.thumbnailMaxPixelSize))
    }

    /// Re-encoding is what strips EXIF, so this is the test that proves location does not
    /// leak into the stored file.
    @Test func storedImagesCarryNoMetadata() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        let stored = try await store.save(try TestImage.captured(width: 800, height: 600))
        let displayData = try await store.loadDisplayImageData(fileName: stored.fileName)

        #expect(!ImageProcessing.hasMetadata(displayData))
        #expect(!ImageProcessing.hasMetadata(stored.thumbnailData))
    }

    @Test func eachSaveGetsItsOwnFileName() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        let first = try await store.save(try TestImage.captured(width: 400, height: 400))
        let second = try await store.save(try TestImage.captured(width: 400, height: 400))

        #expect(first.fileName != second.fileName)
    }

    @Test func loadingAMissingFileThrows() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        await #expect(throws: PhotoStoreError.notFound(fileName: "nope.jpg")) {
            try await store.loadDisplayImageData(fileName: "nope.jpg")
        }
    }

    @Test func deleteRemovesTheFile() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        let stored = try await store.save(try TestImage.captured(width: 400, height: 400))
        try await store.delete(fileName: stored.fileName)

        await #expect(throws: PhotoStoreError.notFound(fileName: stored.fileName)) {
            try await store.loadDisplayImageData(fileName: stored.fileName)
        }
    }

    /// Deleting the same photo twice happens whenever a delete is retried, and it must not
    /// be an error.
    @Test func deletingSomethingAlreadyGoneIsNotAnError() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        try await store.delete(fileName: "never-existed.jpg")
    }

    @Test func sweepRemovesOnlyTheFilesNoRecordPointsAt() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        let kept = try await store.save(try TestImage.captured(width: 400, height: 400))
        let orphan = try await store.save(try TestImage.captured(width: 400, height: 400))

        let removed = try await store.removeOrphans(keeping: [kept.fileName])

        #expect(removed == 1)
        _ = try await store.loadDisplayImageData(fileName: kept.fileName)
        await #expect(throws: PhotoStoreError.notFound(fileName: orphan.fileName)) {
            try await store.loadDisplayImageData(fileName: orphan.fileName)
        }
    }

    @Test func sweepingAnEmptyOrAbsentDirectoryIsHarmless() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        #expect(try await store.removeOrphans(keeping: []) == 0)
    }

    @Test func sweepWithNothingKnownClearsEverything() async throws {
        let (store, directory) = makeStore()
        defer { cleanUp(directory) }

        _ = try await store.save(try TestImage.captured(width: 400, height: 400))
        _ = try await store.save(try TestImage.captured(width: 400, height: 400))

        #expect(try await store.removeOrphans(keeping: []) == 2)
    }
}

struct InMemoryPhotoStoreTests {
    @Test func behavesLikeTheFileStoreForTheOperationsThatMatter() async throws {
        let store = InMemoryPhotoStore()

        let stored = try await store.save(try TestImage.captured(width: 1000, height: 800))
        #expect(await store.storedFileNames.contains(stored.fileName))

        let loaded = try await store.loadDisplayImageData(fileName: stored.fileName)
        #expect(!loaded.isEmpty)

        try await store.delete(fileName: stored.fileName)
        await #expect(throws: PhotoStoreError.notFound(fileName: stored.fileName)) {
            try await store.loadDisplayImageData(fileName: stored.fileName)
        }
    }

    @Test func sweepsOrphans() async throws {
        let store = InMemoryPhotoStore()
        let kept = try await store.save(try TestImage.captured(width: 400, height: 400))
        _ = try await store.save(try TestImage.captured(width: 400, height: 400))

        #expect(try await store.removeOrphans(keeping: [kept.fileName]) == 1)
        #expect(await store.storedFileNames == [kept.fileName])
    }
}

@MainActor
struct PhotoPersistenceTests {
    @Test func aSavedMealKeepsItsPhotoReferenceAndThumbnail() async throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let repository = ExperienceRepository(context: container.mainContext)
        let store = InMemoryPhotoStore()

        let stored = try await store.save(try TestImage.captured(width: 1200, height: 900))
        var draft = ExperienceDraft(timestamp: Date(timeIntervalSince1970: 1_770_000_000), foodName: "Ramen")
        draft.attach(stored)

        let created = try repository.create(from: draft)

        #expect(created.photoFileName == stored.fileName)
        #expect(created.thumbnailData == stored.thumbnailData)
        #expect(created.snapshot.photoReference == stored.fileName)
    }

    @Test func removingAPhotoClearsBothFields() async throws {
        let store = InMemoryPhotoStore()
        let stored = try await store.save(try TestImage.captured(width: 400, height: 400))

        var draft = ExperienceDraft(timestamp: Date(), foodName: "Toast")
        draft.attach(stored)
        #expect(draft.hasPhoto)

        draft.removePhoto()

        #expect(!draft.hasPhoto)
        #expect(draft.photoFileName == nil)
        #expect(draft.thumbnailData == nil)
    }

    /// A meal without a photo is a legitimate record — nothing in the form is mandatory.
    @Test func mealsWithoutPhotosSaveFine() throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let repository = ExperienceRepository(context: container.mainContext)

        let created = try repository.create(
            from: ExperienceDraft(timestamp: Date(), foodName: "Cereal")
        )

        #expect(created.photoFileName == nil)
        #expect(created.thumbnailData == nil)
    }

    @Test func theSweepKeepsPhotosThatRecordsStillPointAt() async throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let repository = ExperienceRepository(context: container.mainContext)
        let store = InMemoryPhotoStore()

        let kept = try await store.save(try TestImage.captured(width: 400, height: 400))
        let orphan = try await store.save(try TestImage.captured(width: 400, height: 400))

        var draft = ExperienceDraft(timestamp: Date(), foodName: "Ramen")
        draft.attach(kept)
        _ = try repository.create(from: draft)

        await PhotoMaintenance.sweepOrphans(context: container.mainContext, store: store)

        let remaining = await store.storedFileNames
        #expect(remaining.contains(kept.fileName))
        #expect(!remaining.contains(orphan.fileName))
    }

    /// The case the sweep exists for: a meal is deleted, its file is left behind, and the
    /// next launch cleans it up.
    @Test func theSweepCollectsPhotosLeftBehindByADeletedMeal() async throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let repository = ExperienceRepository(context: container.mainContext)
        let store = InMemoryPhotoStore()

        let stored = try await store.save(try TestImage.captured(width: 400, height: 400))
        var draft = ExperienceDraft(timestamp: Date(), foodName: "Ramen")
        draft.attach(stored)
        let created = try repository.create(from: draft)

        try repository.delete(created)
        #expect(await store.storedFileNames.contains(stored.fileName))

        await PhotoMaintenance.sweepOrphans(context: container.mainContext, store: store)

        #expect(await store.storedFileNames.isEmpty)
    }
}

@MainActor
struct CaptureModelTests {
    @Test func attachingALibraryPhotoAdoptsItsTimeAndPlace() async throws {
        let model = CaptureModel(now: Date(timeIntervalSince1970: 1_770_000_000))
        let store = InMemoryPhotoStore()

        let capturedAt = try #require(
            ExifMetadata.date(fromExifString: "2026:08:07 08:15:00", timeZone: .current)
        )
        let metadata = PhotoMetadata(
            capturedAt: capturedAt,
            coordinate: Coordinate(latitude: 49.28, longitude: -123.12)
        )

        model.attach(try TestImage.captured(width: 800, height: 600, metadata: metadata), using: store)
        await model.finishPhotoStorage()

        #expect(model.draft.timestamp == capturedAt)
        #expect(model.draft.mealType == .breakfast)
        #expect(model.draft.coordinate == Coordinate(latitude: 49.28, longitude: -123.12))
        #expect(model.draft.hasPhoto)
    }

    /// A live camera capture has no EXIF, so the clock stands.
    @Test func aCameraCaptureLeavesTheClockAlone() async throws {
        let now = Date(timeIntervalSince1970: 1_770_000_000)
        let model = CaptureModel(now: now)
        let store = InMemoryPhotoStore()

        model.attach(try TestImage.captured(width: 800, height: 600), using: store)
        await model.finishPhotoStorage()

        #expect(model.draft.timestamp == now)
        #expect(model.draft.hasPhoto)
    }

    /// Photo metadata must not undo a meal type the user has already corrected.
    @Test func anEditedMealTypeSurvivesAttachingAPhoto() async throws {
        let model = CaptureModel(now: Date(timeIntervalSince1970: 1_770_000_000))
        let store = InMemoryPhotoStore()

        model.draft.mealType = .snack
        model.draft.markEdited(.mealType)

        let breakfastTime = try #require(
            ExifMetadata.date(fromExifString: "2026:08:07 08:15:00", timeZone: .current)
        )
        let metadata = PhotoMetadata(capturedAt: breakfastTime, coordinate: nil)

        model.attach(try TestImage.captured(width: 400, height: 400, metadata: metadata), using: store)
        await model.finishPhotoStorage()

        #expect(model.draft.mealType == .snack)
    }

    @Test func removingAPhotoLeavesTheRestOfTheDraftIntact() async throws {
        let model = CaptureModel(now: Date(timeIntervalSince1970: 1_770_000_000))
        let store = InMemoryPhotoStore()

        model.draft.foodName = "Ramen"
        model.draft.rating = 5
        model.attach(try TestImage.captured(width: 400, height: 400), using: store)
        await model.finishPhotoStorage()

        model.removePhoto()

        #expect(!model.draft.hasPhoto)
        #expect(model.previewImageData == nil)
        #expect(model.draft.foodName == "Ramen")
        #expect(model.draft.rating == 5)
    }

    /// Retaking supersedes the first encode; only the last photo may end up attached.
    @Test func retakingReplacesTheStoredPhoto() async throws {
        let model = CaptureModel(now: Date(timeIntervalSince1970: 1_770_000_000))
        let store = InMemoryPhotoStore()

        model.attach(try TestImage.captured(width: 400, height: 400), using: store)
        await model.finishPhotoStorage()
        let first = model.draft.photoFileName

        model.attach(try TestImage.captured(width: 500, height: 500), using: store)
        await model.finishPhotoStorage()
        let second = model.draft.photoFileName

        #expect(first != nil)
        #expect(second != nil)
        #expect(first != second)
    }

    @Test func finishingWithNoPhotoPendingIsANoOp() async {
        let model = CaptureModel(now: Date(timeIntervalSince1970: 1_770_000_000))

        await model.finishPhotoStorage()

        #expect(!model.draft.hasPhoto)
        #expect(!model.isStoringPhoto)
    }
}
