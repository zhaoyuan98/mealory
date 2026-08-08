import SwiftData
import SwiftUI

@main
struct MealoryApp: App {
    private let container = ModelContainerFactory.makeAppContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
