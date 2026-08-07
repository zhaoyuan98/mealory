import SwiftUI

struct EmptyJournalView: View {
    var body: some View {
        ContentUnavailableView {
            Label("No meals yet", systemImage: "fork.knife")
        } description: {
            Text("Tap the camera button to log the first thing you eat.")
        }
    }
}

#Preview {
    EmptyJournalView()
}
