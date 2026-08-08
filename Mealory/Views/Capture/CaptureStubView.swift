import SwiftUI

/// Placeholder for the capture flow. Present as a full-screen modal task flow at M4,
/// where the confirm screen must appear the instant the shutter fires.
struct CaptureStubView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("Capture coming soon", systemImage: "camera")
            } description: {
                Text("Photo capture and the confirm screen arrive at milestone M4.")
            }
            .navigationTitle("Log Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    CaptureStubView()
}
