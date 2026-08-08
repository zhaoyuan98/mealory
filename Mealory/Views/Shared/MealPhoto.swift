import SwiftUI

/// Renders a meal photo, degrading to a placeholder when there is none.
///
/// The missing-photo path is not only for M0's sample data: a meal can legitimately
/// be saved without a photo, so every photo surface needs this fallback.
struct MealPhoto: View {
    let reference: String?
    var height: CGFloat?
    var cornerRadius: CGFloat = 0

    var body: some View {
        photoOrPlaceholder
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .clipShape(.rect(cornerRadius: cornerRadius))
    }

    @ViewBuilder
    private var photoOrPlaceholder: some View {
        if let image = loadedImage {
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            placeholder
        }
    }

    /// M0 loads from the asset catalog. At M3 this becomes an async read from the
    /// photo store, keyed by file name.
    private var loadedImage: Image? {
        guard let reference, !reference.isEmpty else {
            return nil
        }
        guard UIImage(named: reference) != nil else {
            return nil
        }
        return Image(reference)
    }

    private var placeholder: some View {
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

#Preview {
    VStack(spacing: 16) {
        MealPhoto(reference: nil, height: 200, cornerRadius: 16)
        MealPhoto(reference: "missing-asset", height: 120, cornerRadius: 16)
    }
    .padding()
}
