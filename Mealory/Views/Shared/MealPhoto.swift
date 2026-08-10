import SwiftUI
import UIKit

/// Renders whatever photo bytes are to hand, degrading to a placeholder when there are
/// none — a meal without a photo is a legitimate record, not an error state.
struct MealThumbnail: View {
    /// The stored thumbnail derivative, or freshly captured bytes.
    var data: Data?
    /// An asset-catalog name, used only by SwiftUI Previews.
    var assetReference: String?
    var height: CGFloat?
    var cornerRadius: CGFloat = 0

    var body: some View {
        content
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .clipShape(.rect(cornerRadius: cornerRadius))
    }

    @ViewBuilder
    private var content: some View {
        if let image = MealImageLoader.image(data: data, assetReference: assetReference) {
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            MealPhotoPlaceholder()
        }
    }
}

/// Shows the thumbnail immediately, then swaps in the full-size file once it has loaded.
///
/// This is what the two derivatives from §7.2 buy: the screen is never blank, and the
/// larger read happens off the main thread while the user is already looking at something.
struct MealPhotoView: View {
    let fileName: String?
    let thumbnailData: Data?
    var assetReference: String?
    var height: CGFloat?

    @Environment(\.photoStore) private var photoStore
    @State private var fullSizeData: Data?

    var body: some View {
        MealThumbnail(
            data: fullSizeData ?? thumbnailData,
            assetReference: assetReference,
            height: height
        )
        .task(id: fileName) {
            await loadFullSize()
        }
    }

    private func loadFullSize() async {
        fullSizeData = nil
        guard let fileName else {
            return
        }
        do {
            fullSizeData = try await photoStore.loadDisplayImageData(fileName: fileName)
        } catch {
            // The thumbnail is already on screen, so a missing file degrades quietly
            // rather than replacing the meal with an error.
            fullSizeData = nil
        }
    }
}

struct MealPhotoPlaceholder: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(.systemGray5), Color(.systemGray4)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "fork.knife")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(.secondary)
        }
    }
}

private enum MealImageLoader {
    static func image(data: Data?, assetReference: String?) -> Image? {
        if let data, let decoded = UIImage(data: data) {
            return Image(uiImage: decoded)
        }
        guard let assetReference, !assetReference.isEmpty else {
            return nil
        }
        guard UIImage(named: assetReference) != nil else {
            return nil
        }
        return Image(assetReference)
    }
}

#Preview {
    VStack(spacing: 16) {
        MealThumbnail(data: nil, height: 200, cornerRadius: 16)
        MealThumbnail(data: nil, assetReference: "missing-asset", height: 120, cornerRadius: 16)
    }
    .padding()
}
