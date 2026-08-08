import SwiftUI

private struct PhotoStoreKey: EnvironmentKey {
    static let defaultValue: any PhotoStore = FilePhotoStore.shared
}

extension EnvironmentValues {
    var photoStore: any PhotoStore {
        get { return self[PhotoStoreKey.self] }
        set { self[PhotoStoreKey.self] = newValue }
    }
}
