import SwiftUI

@main
struct LanguageIslandApp: App {
    @State private var purchases = PurchaseManager()
    @State private var learning = LearningStore()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(purchases)
                .environment(learning)
        }
    }
}
