import SwiftUI

/// Interactive rating.
///
/// Tapping the current rating clears it, because "I logged this but haven't decided"
/// is a real state and there must be a way back to it.
struct StarRatingPicker: View {
    @Binding var rating: Int?
    var size: CGFloat = 30

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { position in
                Button {
                    toggle(position)
                } label: {
                    Image(systemName: symbolName(at: position))
                        .font(.system(size: size))
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(position) star\(position == 1 ? "" : "s")")
            }

            Spacer()

            if rating != nil {
                Button("Clear") {
                    rating = nil
                }
                .font(.footnote)
            }
        }
    }

    private func toggle(_ position: Int) {
        if rating == position {
            rating = nil
        } else {
            rating = position
        }
    }

    private func symbolName(at position: Int) -> String {
        guard let rating else {
            return "star"
        }
        if position <= rating {
            return "star.fill"
        }
        return "star"
    }
}

#Preview {
    @Previewable @State var rating: Int? = 3
    return StarRatingPicker(rating: $rating).padding()
}
