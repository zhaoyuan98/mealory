import SwiftUI

/// The photo area at the top of the meal form, and the state it needs.
///
/// Bundled into one value rather than six parameters on `MealFormView`, so create and edit
/// hand it the same shape.
struct PhotoSlot {
    /// Freshly captured bytes, shown before the store has finished encoding.
    var previewData: Data?
    var thumbnailData: Data?
    var isStoring: Bool = false
    var onChange: () -> Void
    var onRemove: () -> Void

    var hasImage: Bool {
        return previewData != nil || thumbnailData != nil
    }
}

struct PhotoSlotView: View {
    let slot: PhotoSlot

    var body: some View {
        VStack(spacing: 0) {
            Button(action: slot.onChange) {
                photoArea
            }
            .buttonStyle(.plain)

            if slot.hasImage {
                actions
            }
        }
    }

    private var photoArea: some View {
        MealThumbnail(
            data: slot.previewData ?? slot.thumbnailData,
            height: 220
        )
        .overlay(alignment: .center) {
            if !slot.hasImage {
                addPrompt
            }
        }
        .overlay(alignment: .topTrailing) {
            if slot.isStoring {
                ProgressView()
                    .padding(8)
                    .background(.ultraThinMaterial, in: .circle)
                    .padding(10)
            }
        }
    }

    private var addPrompt: some View {
        VStack(spacing: 6) {
            Image(systemName: "camera.fill")
                .font(.title2)
            Text("Add a photo")
                .font(.subheadline)
        }
        .foregroundStyle(.secondary)
    }

    private var actions: some View {
        HStack {
            Button("Replace", systemImage: "arrow.triangle.2.circlepath", action: slot.onChange)
            Spacer()
            Button("Remove", systemImage: "trash", role: .destructive, action: slot.onRemove)
        }
        .font(.footnote)
        .padding(.horizontal, 4)
        .padding(.top, 10)
    }
}
