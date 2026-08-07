import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Journal", systemImage: "book.closed") {
                TimelineView()
            }
            Tab("Insights", systemImage: "chart.bar") {
                InsightsView()
            }
            Tab("Discover", systemImage: "sparkles") {
                RecommendationsView()
            }
        }
    }
}

#Preview {
    RootView()
}
