// Architecture: MVIStateMachine
// Layer: Data

import Foundation
import StoreKit

struct OGCSubscriptionPlan: Identifiable, Equatable, Sendable {
    let id: String
    let ogcTitle: String
    let ogcSuffix: String
    let ogcFallbackPrice: String
    let ogcTrialDays: Int
}

@MainActor
final class OGCSubscriptionStore: ObservableObject {
    @Published private(set) var ogcProducts: [Product] = []
    @Published private(set) var ogcEntitled: Bool
    @Published private(set) var ogcBusy = false
    @Published var ogcNotice: String?

    let ogcPlans: [OGCSubscriptionPlan]
    private let ogcPreferences: OGCAppPreferences
    private let ogcConfiguration: OGCAppConfiguration

    init(
        ogcPreferences: OGCAppPreferences,
        ogcConfiguration: OGCAppConfiguration
    ) {
        self.ogcPreferences = ogcPreferences
        self.ogcConfiguration = ogcConfiguration
        self.ogcEntitled = ogcPreferences.ogcEntitlement
        self.ogcPlans = [
            OGCSubscriptionPlan(
                id: ogcConfiguration.ogcWeeklyProductID,
                ogcTitle: OGCCopy.ogcPlanWeekly,
                ogcSuffix: OGCCopy.ogcPlanSuffixWeekly,
                ogcFallbackPrice: ogcConfiguration.ogcWeeklyFallbackPrice,
                ogcTrialDays: ogcConfiguration.ogcWeeklyTrialDays
            ),
            OGCSubscriptionPlan(
                id: ogcConfiguration.ogcYearlyProductID,
                ogcTitle: OGCCopy.ogcYearly,
                ogcSuffix: OGCCopy.ogcYearlySuffix,
                ogcFallbackPrice: ogcConfiguration.ogcYearlyFallbackPrice,
                ogcTrialDays: 0
            )
        ]
    }

    var ogcHasEntitlement: Bool { ogcEntitled }

    func ogcProduct(ogcProductID: String) -> Product? {
        ogcProducts.first { $0.id == ogcProductID }
    }

    func ogcDisplayPrice(ogcPlan: OGCSubscriptionPlan) -> String {
        ogcProduct(ogcProductID: ogcPlan.id)?.displayPrice ?? ogcPlan.ogcFallbackPrice
    }

    func ogcLoadProducts() async {
        do {
            let ogcLoaded = try await Product.products(for: ogcPlans.map(\.id))
            ogcProducts = ogcLoaded.sorted { ogcLhs, ogcRhs in
                let ogcLeftIndex = ogcPlans.firstIndex(where: { $0.id == ogcLhs.id }) ?? 0
                let ogcRightIndex = ogcPlans.firstIndex(where: { $0.id == ogcRhs.id }) ?? 0
                return ogcLeftIndex < ogcRightIndex
            }
        } catch {
            ogcProducts = []
            ogcNotice = OGCCopy.ogcPurchaseUnavailable
        }
    }

    func ogcRefreshEntitlement() async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ogcUITestEntitled") {
            ogcSetEntitlement(true)
            return
        }
        #endif
        var ogcActive = false
        for await ogcResult in Transaction.currentEntitlements {
            guard case .verified(let ogcTransaction) = ogcResult else { continue }
            guard ogcPlans.contains(where: { $0.id == ogcTransaction.productID }) else { continue }
            guard ogcTransaction.revocationDate == nil else { continue }
            if let ogcExpiration = ogcTransaction.expirationDate, ogcExpiration <= Date() {
                continue
            }
            ogcActive = true
        }
        if ogcActive || ogcProducts.isEmpty == false {
            ogcSetEntitlement(ogcActive)
        }
    }

    func ogcPurchase(ogcProductID: String) async -> Bool {
        guard !ogcBusy else { return false }
        ogcBusy = true
        defer { ogcBusy = false }
        ogcNotice = nil
        if ogcProduct(ogcProductID: ogcProductID) == nil {
            await ogcLoadProducts()
        }
        guard let ogcProduct = ogcProduct(ogcProductID: ogcProductID) else {
            ogcNotice = OGCCopy.ogcPurchaseUnavailable
            return false
        }
        do {
            let ogcResult = try await ogcProduct.purchase()
            switch ogcResult {
            case .success(let ogcVerification):
                guard case .verified(let ogcTransaction) = ogcVerification else {
                    ogcNotice = OGCCopy.ogcPurchaseFailed
                    return false
                }
                await ogcTransaction.finish()
                await ogcRefreshEntitlement()
                if ogcHasEntitlement {
                    ogcNotice = OGCCopy.ogcPurchaseSuccess
                    return true
                }
                ogcNotice = OGCCopy.ogcPurchaseFailed
                return false
            case .pending:
                ogcNotice = OGCCopy.ogcPurchasePending
                return false
            case .userCancelled:
                return false
            @unknown default:
                ogcNotice = OGCCopy.ogcPurchaseFailed
                return false
            }
        } catch {
            ogcNotice = OGCCopy.ogcPurchaseFailed
            return false
        }
    }

    func ogcRestore() async -> Bool {
        guard !ogcBusy else { return false }
        ogcBusy = true
        defer { ogcBusy = false }
        ogcNotice = nil
        do {
            try await AppStore.sync()
            await ogcRefreshEntitlement()
            if ogcHasEntitlement {
                ogcNotice = OGCCopy.ogcRestoreSuccess
                return true
            }
            ogcNotice = OGCCopy.ogcRestoreFailed
            return false
        } catch {
            ogcNotice = OGCCopy.ogcRestoreFailed
            return false
        }
    }

    func ogcClearNotice() {
        ogcNotice = nil
    }

    private func ogcSetEntitlement(_ ogcValue: Bool) {
        ogcEntitled = ogcValue
        ogcPreferences.ogcStoreEntitlement(ogcValue)
    }
}
