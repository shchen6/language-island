import SwiftUI

@main
struct LanguageIslandApp: App {
    @State private var purchases = PurchaseManager()

    var body: some Scene {
        WindowGroup {
            NativeAppShell()
                .environment(purchases)
        }
    }
}

struct NativeAppShell: View {
    @Environment(PurchaseManager.self) private var purchases

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("语言小岛")
                    .font(.largeTitle.bold())
                Text("粤语主修 · 日语 · 韩语")
                    .foregroundStyle(.secondary)
                Label("原生 iOS 工程基础已建立", systemImage: "checkmark.circle")
                if purchases.hasLifetimeAccess {
                    Text("终身完整版已解锁")
                        .font(.headline)
                } else {
                    LifetimePaywall()
                }
            }
            .padding()
            .navigationTitle("Language Island")
        }
    }
}
