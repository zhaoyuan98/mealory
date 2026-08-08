import Foundation
import ImageIO

/// Reads capture time and location out of a source image.
///
/// The parsing steps take plain values rather than image data so they can be tested
/// directly, which matters because EXIF date strings and GPS hemisphere references are
/// both easy to get subtly wrong.
enum ExifMetadata {
    static func metadata(from source: Data) -> PhotoMetadata {
        guard let imageSource = CGImageSourceCreateWithData(source as CFData, nil) else {
            return .none
        }
        guard let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil)
            as? [CFString: Any] else {
            return .none
        }

        var capturedAt: Date?
        if let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any],
           let dateString = exif[kCGImagePropertyExifDateTimeOriginal] as? String {
            capturedAt = date(fromExifString: dateString)
        }

        var coordinate: Coordinate?
        if let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any] {
            coordinate = self.coordinate(
                latitude: gps[kCGImagePropertyGPSLatitude] as? Double,
                latitudeRef: gps[kCGImagePropertyGPSLatitudeRef] as? String,
                longitude: gps[kCGImagePropertyGPSLongitude] as? Double,
                longitudeRef: gps[kCGImagePropertyGPSLongitudeRef] as? String
            )
        }

        return PhotoMetadata(capturedAt: capturedAt, coordinate: coordinate)
    }

    /// EXIF writes "2026:08:07 19:20:00" with no time zone, so it is read as local time —
    /// which is what the photographer's clock said, and what the journal should show.
    static func date(
        fromExifString string: String,
        timeZone: TimeZone = .current,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        formatter.timeZone = timeZone
        formatter.calendar = calendar
        return formatter.date(from: string)
    }

    /// EXIF stores magnitudes with a separate hemisphere reference; a missing or unexpected
    /// reference is treated as no location rather than silently placing the meal in the
    /// wrong hemisphere.
    static func coordinate(
        latitude: Double?,
        latitudeRef: String?,
        longitude: Double?,
        longitudeRef: String?
    ) -> Coordinate? {
        guard let latitude, let longitude else {
            return nil
        }
        guard let signedLatitude = signed(latitude, reference: latitudeRef, negative: "S"),
              let signedLongitude = signed(longitude, reference: longitudeRef, negative: "W") else {
            return nil
        }
        if abs(signedLatitude) > 90 || abs(signedLongitude) > 180 {
            return nil
        }
        // Exactly (0, 0) is Null Island: almost always a missing fix, never a restaurant.
        if signedLatitude == 0 && signedLongitude == 0 {
            return nil
        }
        return Coordinate(latitude: signedLatitude, longitude: signedLongitude)
    }

    private static func signed(
        _ magnitude: Double,
        reference: String?,
        negative: String
    ) -> Double? {
        guard let reference = reference?.uppercased() else {
            return nil
        }
        if reference == negative {
            return -abs(magnitude)
        }
        // The only other valid references are the positive hemispheres.
        let positives = ["N", "E"]
        if positives.contains(reference) {
            return abs(magnitude)
        }
        return nil
    }
}
