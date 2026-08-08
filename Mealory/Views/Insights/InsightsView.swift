import SwiftUI

/// Phase 6. Deterministic aggregation over snapshots — no machine learning.
struct InsightsView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("Insights", systemImage: "chart.bar")
            } description: {
                Text("Favourite cuisines, foods and restaurants appear here once there are meals to summarise.")
            }
            .navigationTitle("Insights")
        }
    }
}

#Preview {
    InsightsView()
}
