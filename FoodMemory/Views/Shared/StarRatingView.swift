import SwiftUI

/// Read-only rating display. The interactive picker arrives with the capture flow
/// at M4, where rating must be tappable the instant the shutter fires.
struct StarRatingView: View {
    let rating: Int?
    var size: CGFloat = 12

    var body: some View {
        if let rating {
            stars(for: rating)
        } else {
            Text("Not rated")
                .font(.system(size: size))
                .foregroundStyle(.secondary)
        }
    }

    private func stars(for rating: Int) -> some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { position in
                Image(systemName: symbolName(at: position, rating: rating))
                    .font(.system(size: size))
            }
        }
        .foregroundStyle(.orange)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rated \(rating) out of 5")
    }

    private func symbolName(at position: Int, rating: Int) -> String {
        if position <= rating {
            return "star.fill"
        }
        return "star"
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 8) {
        StarRatingView(rating: 5)
        StarRatingView(rating: 3)
        StarRatingView(rating: nil)
    }
}
