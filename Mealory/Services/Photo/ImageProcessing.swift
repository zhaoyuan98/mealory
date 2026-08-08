import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Resizing and encoding via ImageIO rather than `UIImage`.
///
/// Two reasons: `CGImage` and `Data` cross actor boundaries cleanly under Swift 6, and
/// re-encoding through a `CGImageDestination` without copying properties drops all EXIF
/// as a side effect — so stripping metadata costs nothing extra.
enum ImageProcessing {
    /// Downsamples so the long edge is at most `maxPixelSize`, then encodes as JPEG.
    /// Never upscales: a small original comes back at its own size.
    static func downsampledJPEGData(
        from source: Data,
        maxPixelSize: Int,
        quality: Double
    ) throws -> Data {
        guard let imageSource = CGImageSourceCreateWithData(source as CFData, nil) else {
            throw PhotoStoreError.unreadableImage
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            // Applies the EXIF orientation, so photos are not stored sideways.
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]

        guard let image = CGImageSourceCreateThumbnailAtIndex(
            imageSource,
            0,
            options as CFDictionary
        ) else {
            throw PhotoStoreError.unreadableImage
        }

        return try jpegData(from: image, quality: quality)
    }

    static func jpegData(from image: CGImage, quality: Double) throws -> Data {
        let buffer = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            buffer,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            throw PhotoStoreError.encodingFailed
        }

        // No source properties are passed, so nothing from the original EXIF survives.
        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality,
        ]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw PhotoStoreError.encodingFailed
        }
        return buffer as Data
    }

    static func pixelSize(of source: Data) -> CGSize? {
        guard let imageSource = CGImageSourceCreateWithData(source as CFData, nil) else {
            return nil
        }
        guard let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil)
            as? [CFString: Any] else {
            return nil
        }
        guard let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int else {
            return nil
        }
        return CGSize(width: width, height: height)
    }

    /// True when the encoded image carries EXIF or GPS, used to prove stripping worked.
    static func hasMetadata(_ source: Data) -> Bool {
        guard let imageSource = CGImageSourceCreateWithData(source as CFData, nil) else {
            return false
        }
        guard let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil)
            as? [CFString: Any] else {
            return false
        }
        if properties[kCGImagePropertyGPSDictionary] != nil {
            return true
        }
        guard let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] else {
            return false
        }
        return exif[kCGImagePropertyExifDateTimeOriginal] != nil
    }
}
