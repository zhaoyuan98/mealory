import SwiftUI
import UIKit

/// SwiftUI has no native camera view, so a representable is unavoidable at some level.
/// `UIImagePickerController` is ~30 lines and gives a working system camera today; a custom
/// `AVCaptureSession` is the Phase 9 answer if shutter latency turns out to hurt the
/// 10–15 second budget. See docs/plan-phase-1-3.md §7.5.
struct CameraPicker: UIViewControllerRepresentable {
    let onCapture: (CapturedPhoto) -> Void
    let onCancel: () -> Void

    static var isAvailable: Bool {
        return UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        return Coordinator(onCapture: onCapture, onCancel: onCancel)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onCapture: (CapturedPhoto) -> Void
        private let onCancel: () -> Void

        init(onCapture: @escaping (CapturedPhoto) -> Void, onCancel: @escaping () -> Void) {
            self.onCapture = onCapture
            self.onCancel = onCancel
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            guard let image = info[.originalImage] as? UIImage,
                  let data = image.jpegData(compressionQuality: 1.0) else {
                onCancel()
                return
            }

            // A live capture has no EXIF to read, so the clock and Phase 5's location
            // lookup are the only sources for when and where.
            onCapture(CapturedPhoto(originalData: data, metadata: .none))
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }
    }
}
