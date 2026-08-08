import CoreGraphics
import Foundation
@testable import Mealory

/// Generates JPEGs at test time rather than committing binary fixtures, so the sizes under
/// test are explicit in the test itself.
enum TestImage {
    static func jpeg(width: Int, height: Int) throws -> Data {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            throw PhotoStoreError.encodingFailed
        }

        // A gradient rather than a flat fill: a solid colour compresses so well that size
        // assertions stop meaning anything.
        let steps = max(width, 1)
        for column in 0..<steps {
            let intensity = Double(column) / Double(steps)
            context.setFillColor(red: intensity, green: 0.4, blue: 1 - intensity, alpha: 1)
            context.fill(CGRect(x: column, y: 0, width: 1, height: height))
        }

        guard let image = context.makeImage() else {
            throw PhotoStoreError.encodingFailed
        }
        return try ImageProcessing.jpegData(from: image, quality: 0.9)
    }

    static func captured(width: Int, height: Int, metadata: PhotoMetadata = .none) throws -> CapturedPhoto {
        return CapturedPhoto(originalData: try jpeg(width: width, height: height), metadata: metadata)
    }
}
