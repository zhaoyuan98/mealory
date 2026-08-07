import SwiftUI

/// Phase 7. Transparent scoring over the user's own history, with an explanation
/// attached to every suggestion.
struct RecommendationsView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("Discover", systemImage: "sparkles")
            } description: {
                Text("Suggestions based on what you've rated highly and haven't eaten in a while.")
            }
            .navigationTitle("Discover")
        }
    }
}

#Preview {
    RecommendationsView()
}
