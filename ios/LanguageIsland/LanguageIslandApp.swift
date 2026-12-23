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
                #if DEBUG
                .task {
                    switch ProcessInfo.processInfo.arguments.last {
                    case "--evidence-words": learning.selectedTab = .library
                    case "--evidence-dialogue": learning.selectedTab = .companion
                    case "--evidence-practice": learning.selectedTab = .practice
                    case "--evidence-profile": learning.selectedTab = .mine
                    default: break
                    }
                }
                #endif
        }
    }
}
