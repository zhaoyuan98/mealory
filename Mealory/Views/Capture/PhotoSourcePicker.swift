import PhotosUI
import SwiftUI

/// Which photo source is currently being asked for. `chooser` shows the menu; the other two
/// jump straight to a source, which is how the capture flow keeps the camera one tap from
/// the journal while the edit screen still offers a choice.
enum PhotoSourceRequest: Equatable {
    case chooser
    case camera
    case library
}

private struct PhotoSourceModifier: ViewModifier {
    @Binding var request: PhotoSourceRequest?
    let onPicked: (CapturedPhoto) -> Void
    let onError: (String) -> Void

    @State private var libraryItem: PhotosPickerItem?

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                "Photo",
                isPresented: presenting(.chooser),
                titleVisibility: .hidden
            ) {
                if CameraPicker.isAvailable {
                    Button("Take Photo") { request = .camera }
                }
                Button("Choose from Library") { request = .library }
            }
            .fullScreenCover(isPresented: presenting(.camera)) {
                CameraPicker(
                    onCapture: { captured in
                        request = nil
                        onPicked(captured)
                    },
                    onCancel: { request = nil }
                )
                .ignoresSafeArea()
            }
            .photosPicker(
                isPresented: presenting(.library),
                selection: $libraryItem,
                matching: .images
            )
            .onChange(of: libraryItem) {
                loadLibrarySelection()
            }
    }

    /// The `request == target` guard matters: a chooser button sets the request to a real
    /// source, and the dialog's own dismissal must not immediately clear it again.
    private func presenting(_ target: PhotoSourceRequest) -> Binding<Bool> {
        return Binding(
            get: { return request == target },
            set: { isShowing in
                if !isShowing && request == target {
                    request = nil
                }
            }
        )
    }

    private func loadLibrarySelection() {
        guard let libraryItem else {
            return
        }
        Task {
            do {
                guard let data = try await libraryItem.loadTransferable(type: Data.self) else {
                    self.libraryItem = nil
                    return
                }
                // Read the EXIF here; the store strips it when it re-encodes. A photo taken
                // at lunch and logged at midnight should still record lunch.
                let metadata = ExifMetadata.metadata(from: data)
                onPicked(CapturedPhoto(originalData: data, metadata: metadata))
            } catch {
                onError("That photo could not be read.")
            }
            self.libraryItem = nil
            self.request = nil
        }
    }
}

extension View {
    func photoSourcePicker(
        request: Binding<PhotoSourceRequest?>,
        onPicked: @escaping (CapturedPhoto) -> Void,
        onError: @escaping (String) -> Void
    ) -> some View {
        return modifier(
            PhotoSourceModifier(request: request, onPicked: onPicked, onError: onError)
        )
    }
}
