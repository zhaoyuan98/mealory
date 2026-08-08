import SwiftData
import SwiftUI

/// Photo → rate → save.
///
/// The camera opens on appear so the common path is one tap from the journal. Cancelling it
/// lands on the form rather than backing out entirely, because "log this without a photo"
/// and "pick one from my library instead" both have to stay reachable.
struct CaptureFlowView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.photoStore) private var photoStore
    @Environment(\.dismiss) private var dismiss

    @State private var model = CaptureModel()
    @State private var photoRequest: PhotoSourceRequest?
    @State private var hasOfferedCamera = false
    @State private var saveError: String?

    var body: some View {
        MealFormView(
            mode: .create,
            draft: $model.draft,
            onSave: save,
            onCancel: { dismiss() },
            photoSlot: photoSlot
        )
        .photoSourcePicker(
            request: $photoRequest,
            onPicked: { captured in
                model.attach(captured, using: photoStore)
            },
            onError: { message in
                saveError = message
            }
        )
        .task {
            // First appearance only — returning from the library must not re-open the
            // camera on top of it.
            if !hasOfferedCamera {
                hasOfferedCamera = true
                if CameraPicker.isAvailable {
                    photoRequest = .camera
                }
            }
        }
        .alert("Could not save", isPresented: showingError) {
            Button("OK") { saveError = nil }
        } message: {
            Text(saveError ?? "")
        }
    }

    private var photoSlot: PhotoSlot {
        return PhotoSlot(
            previewData: model.previewImageData,
            thumbnailData: model.draft.thumbnailData,
            isStoring: model.isStoringPhoto,
            onChange: { photoRequest = .chooser },
            onRemove: { model.removePhoto() }
        )
    }

    private var showingError: Binding<Bool> {
        return Binding(
            get: { return saveError != nil },
            set: { isShowing in
                if !isShowing {
                    saveError = nil
                }
            }
        )
    }

    private func save() {
        Task {
            // Encoding has normally finished long before this, but awaiting it means Save
            // can never race the encode and silently drop the photo.
            await model.finishPhotoStorage()
            do {
                _ = try ExperienceRepository(context: context).create(from: model.draft)
                dismiss()
            } catch {
                saveError = error.localizedDescription
            }
        }
    }
}
