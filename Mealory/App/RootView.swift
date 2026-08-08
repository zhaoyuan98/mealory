import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.photoStore) private var photoStore

    var body: some View {
        tabs
            .task {
                // Reconcile the store against the photo directory on the way in, since
                // deleting a record and deleting its file cannot be made atomic across two
                // stores. Cheap, and it also mops up after a crash mid-delete.
                await PhotoMaintenance.sweepOrphans(context: context, store: photoStore)
            }
    }

    private var tabs: some View {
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
        .modelContainer(PreviewData.container())
}
