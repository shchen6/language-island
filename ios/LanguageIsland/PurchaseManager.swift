import Foundation
import StoreKit
import SwiftUI
import Observation

/// StoreKit 2 lifetime unlock. Configure this product in App Store Connect before sandbox testing.
@MainActor
@Observable
final class PurchaseManager {
    static let productID = "com.languageisland.lifetime"
    static let engineProductID = "com.languageisland.ai.engine"

    static func roleProductID(_ roleID: String) -> String {
        "com.languageisland.ai.role.\(roleID)"
    }

    private static var supportedProductIDs: Set<String> {
        Set([productID, engineProductID] + Companion.all.map { roleProductID($0.id) })
    }

    private(set) var product: Product?
    private(set) var verifiedProductIDs: Set<String> = []
    var hasLifetimeAccess: Bool { verifiedProductIDs.contains(Self.productID) }

    func hasAIEntitlements(for role: Companion) -> Bool {
        verifiedProductIDs.contains(Self.engineProductID)
            && verifiedProductIDs.contains(Self.roleProductID(role.id))
    }
    private(set) var isLoading = false
    private(set) var isPurchasing = false
    private(set) var isRestoring = false
    private(set) var purchaseMessage: String?
    @ObservationIgnored nonisolated(unsafe) private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await update in StoreKit.Transaction.updates {
                await self?.process(update)
            }
        }
        Task {
            await refreshEntitlements()
            await loadProduct()
        }
    }

    deinit { updatesTask?.cancel() }

    func loadProduct() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            product = try await Product.products(for: [Self.productID]).first
            if product == nil {
                purchaseMessage = "购买项目暂不可用，请稍后重试。"
            } else if !hasLifetimeAccess {
                purchaseMessage = nil
            }
        } catch {
            purchaseMessage = "暂时无法获取 App Store 商品，请检查网络后重试。"
        }
    }

    func refreshEntitlements() async {
        var verified: Set<String> = []
        for await result in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if Self.supportedProductIDs.contains(transaction.productID),
               transaction.productType == .nonConsumable,
               transaction.revocationDate == nil,
               !transaction.isUpgraded {
                verified.insert(transaction.productID)
            }
        }
        verifiedProductIDs = verified
    }

    func purchase() async {
        guard !isPurchasing, !hasLifetimeAccess else { return }
        guard let product else {
            await loadProduct()
            purchaseMessage = "暂时无法取得购买项目，请稍后重试。"
            return
        }
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let result):
                await process(result)
            case .pending:
                purchaseMessage = "购买正在等待 Apple 确认，完成前不会解锁。"
            case .userCancelled:
                purchaseMessage = nil
            @unknown default:
                purchaseMessage = "暂时无法完成购买，请稍后重试。"
            }
        } catch {
            purchaseMessage = "购买未完成，请稍后重试。"
        }
    }

    func restorePurchases() async {
        guard !isRestoring else { return }
        isRestoring = true
        defer { isRestoring = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            purchaseMessage = !verifiedProductIDs.isEmpty ? "已恢复有效买断权益。" : "未找到此 Apple 账户的有效购买记录。"
        } catch {
            purchaseMessage = "恢复购买失败，请检查网络后重试。"
        }
    }

    private func process(_ result: VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let transaction) = result else {
            purchaseMessage = "交易验证未通过，暂未解锁。"
            return
        }
        if Self.supportedProductIDs.contains(transaction.productID), transaction.productType == .nonConsumable {
            await transaction.finish()
            await refreshEntitlements()
            if transaction.productID == Self.productID {
                purchaseMessage = hasLifetimeAccess ? "终身完整版已解锁。" : nil
            }
        }
    }
}

/// Display Product.displayPrice from StoreKit; never hard-code regional prices in the UI.
struct LifetimePaywall: View {
    @Environment(PurchaseManager.self) private var purchases

    var body: some View {
        VStack(spacing: 16) {
            Text("语言小岛 · 终身完整版").font(.title2.bold())
            Text("一次购买，永久解锁已批准的完整版粤语内容。")
                .multilineTextAlignment(.center)
            if purchases.hasLifetimeAccess {
                Label("终身完整版已解锁", systemImage: "checkmark.seal.fill")
            } else if let product = purchases.product {
                Text(product.displayPrice).font(.largeTitle.bold())
                Button("一次性购买") {
                    Task { await purchases.purchase() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(purchases.isPurchasing)
                if purchases.isPurchasing { ProgressView("正在处理购买…") }
            } else if purchases.isLoading {
                ProgressView("正在获取 App Store 价格…")
            } else {
                Button("重新获取商品") { Task { await purchases.loadProduct() } }
            }
            Button(purchases.isRestoring ? "正在恢复…" : "恢复购买") {
                Task { await purchases.restorePurchases() }
            }
            .buttonStyle(.plain)
            .disabled(purchases.isRestoring)
            if let message = purchases.purchaseMessage {
                Text(message).font(.footnote).foregroundStyle(.secondary)
            }
            Text("非订阅商品，不自动续费。购买与恢复由 Apple App Store 处理。")
                .font(.footnote).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .task {
            await purchases.loadProduct()
            await purchases.refreshEntitlements()
        }
    }
}
