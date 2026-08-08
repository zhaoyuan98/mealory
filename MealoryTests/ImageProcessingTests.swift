import CoreGraphics
import Foundation
import Testing
@testable import Mealory

struct ImageProcessingTests {
    @Test func downsamplesTheLongEdgeToTheLimit() throws {
        let original = try TestImage.jpeg(width: 3000, height: 2000)

        let resized = try ImageProcessing.downsampledJPEGData(
            from: original,
            maxPixelSize: 2048,
            quality: 0.8
        )
        let size = try #require(ImageProcessing.pixelSize(of: resized))

        #expect(max(size.width, size.height) == 2048)
    }

    @Test func preservesAspectRatio() throws {
        let original = try TestImage.jpeg(width: 3000, height: 2000)

        let resized = try ImageProcessing.downsampledJPEGData(
            from: original,
            maxPixelSize: 400,
            quality: 0.7
        )
        let size = try #require(ImageProcessing.pixelSize(of: resized))

        let originalRatio = 3000.0 / 2000.0
        let resizedRatio = size.width / size.height
        #expect(abs(originalRatio - resizedRatio) < 0.02)
    }

    @Test func portraitOrientationDownsamplesTheHeight() throws {
        let original = try TestImage.jpeg(width: 2000, height: 3000)

        let resized = try ImageProcessing.downsampledJPEGData(
            from: original,
            maxPixelSize: 600,
            quality: 0.8
        )
        let size = try #require(ImageProcessing.pixelSize(of: resized))

        #expect(size.height == 600)
        #expect(size.width < 600)
    }

    /// An image already smaller than the limit must come back at its own size — upscaling
    /// would waste bytes and add nothing.
    @Test func neverUpscalesASmallOriginal() throws {
        let original = try TestImage.jpeg(width: 320, height: 240)

        let resized = try ImageProcessing.downsampledJPEGData(
            from: original,
            maxPixelSize: 2048,
            quality: 0.8
        )
        let size = try #require(ImageProcessing.pixelSize(of: resized))

        #expect(size.width == 320)
        #expect(size.height == 240)
    }

    @Test func thumbnailsAreDramaticallySmallerThanDisplayImages() throws {
        let original = try TestImage.jpeg(width: 3000, height: 2000)

        let display = try ImageProcessing.downsampledJPEGData(
            from: original,
            maxPixelSize: PhotoDerivative.displayMaxPixelSize,
            quality: PhotoDerivative.displayQuality
        )
        let thumbnail = try ImageProcessing.downsampledJPEGData(
            from: original,
            maxPixelSize: PhotoDerivative.thumbnailMaxPixelSize,
            quality: PhotoDerivative.thumbnailQuality
        )

        #expect(thumbnail.count < display.count)
        // The inline thumbnail has to stay small enough to sit in the store and sync
        // cheaply; a regression here would be felt at Phase 8, not now.
        #expect(thumbnail.count < 100_000)
    }

    @Test func rejectsDataThatIsNotAnImage() {
        let notAnImage = Data("this is not a photo".utf8)

        #expect(throws: PhotoStoreError.unreadableImage) {
            try ImageProcessing.downsampledJPEGData(
                from: notAnImage,
                maxPixelSize: 400,
                quality: 0.7
            )
        }
    }

    @Test func pixelSizeOfGarbageIsNil() {
        #expect(ImageProcessing.pixelSize(of: Data([0x00, 0x01])) == nil)
    }
}
