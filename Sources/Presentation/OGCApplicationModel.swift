// Architecture: MVIStateMachine
// Layer: Presentation

import Foundation
import StoreKit
import UIKit

enum OGCPendingAction: Equatable, Sendable {
    case ogcWatermarkStyle(Int)
    case ogcWeatherLayer(OGCWeatherLayer)
    case ogcWeatherAlerts
    case ogcStartRecording
}

struct OGCResumeEvent: Equatable, Identifiable, Sendable {
    let ogcID: UUID
    let ogcAction: OGCPendingAction

    var id: UUID { ogcID }
}

enum OGCPaywallPresentation: String, Identifiable {
    case ogcGated
    case ogcMemberCenter
    case ogcStartup

    var id: String { rawValue }

    var ogcSubscriptionContext: OGCSubscriptionContext {
        switch self {
        case .ogcGated, .ogcMemberCenter: .ogcMemberCenter
        case .ogcStartup: .ogcStartup
        }
    }
}

enum OGCSubscriptionContext {
    case ogcOnboarding
    case ogcMemberCenter
    case ogcStartup
}

@MainActor
final class OGCApplicationModel: ObservableObject {
    enum OGCRootStage: Equatable {
        case ogcSplash
        case ogcOnboarding
        case ogcMain
    }

    @Published var ogcRootStage: OGCRootStage = .ogcSplash
    @Published var ogcSelectedTab = 0
    @Published var ogcTabBarHidden = false
    @Published var ogcPaywall: OGCPaywallPresentation?
    @Published var ogcShowUsageNotice = false
    @Published var ogcShowRating = false
    @Published private(set) var ogcResumeEvent: OGCResumeEvent?
    @Published private(set) var ogcPendingAction: OGCPendingAction?

    let ogcFeature: any OGCFeatureAPI
    let ogcConfiguration: OGCAppConfiguration
    let ogcPreferences: OGCAppPreferences
    let ogcSubscription: OGCSubscriptionStore
    let ogcLocation: OGCLocationService
    let ogcWeather: OGCWeatherService
    let ogcNetwork: OGCNetworkMonitor

    private var ogcDidShowRatingThisSession = false
    private var ogcDidStart = false

    init(
        ogcFeature: any OGCFeatureAPI,
        ogcConfiguration: OGCAppConfiguration
    ) {
        self.ogcFeature = ogcFeature
        self.ogcConfiguration = ogcConfiguration
        let ogcPreferences = OGCAppPreferences()
        self.ogcPreferences = ogcPreferences
        self.ogcSubscription = OGCSubscriptionStore(
            ogcPreferences: ogcPreferences,
            ogcConfiguration: ogcConfiguration
        )
        self.ogcLocation = OGCLocationService()
        self.ogcWeather = OGCWeatherService(ogcConfiguration: ogcConfiguration)
        self.ogcNetwork = OGCNetworkMonitor()
    }

    func ogcRunStartup() async {
        guard !ogcDidStart else { return }
        ogcDidStart = true
        Task { [weak self] in
            guard let self else { return }
            await self.ogcSubscription.ogcLoadProducts()
            await self.ogcSubscription.ogcRefreshEntitlement()
            if self.ogcRootStage == .ogcMain,
               self.ogcPaywall == .ogcStartup,
               self.ogcSubscription.ogcHasEntitlement {
                self.ogcPaywall = nil
            }
        }
        try? await Task.sleep(for: .seconds(1.1))
        if ogcPreferences.ogcOnboardingVersion == ogcConfiguration.ogcBundleVersion {
            ogcRootStage = .ogcMain
            ogcShowUsageNotice = !ogcPreferences.ogcUsageConsent
            if !ogcSubscription.ogcHasEntitlement {
                ogcPaywall = .ogcStartup
            }
            ogcMaybeShowRating()
        } else {
            ogcRootStage = .ogcOnboarding
        }
        OGCAnalytics.ogcTrack("app_launch")
    }

    func ogcFinishOnboarding() {
        ogcPreferences.ogcStoreOnboardingVersion(ogcConfiguration.ogcBundleVersion)
        ogcPaywall = nil
        ogcPendingAction = nil
        ogcRootStage = .ogcMain
        ogcSelectedTab = 0
        ogcTabBarHidden = false
        ogcShowUsageNotice = !ogcPreferences.ogcUsageConsent
        ogcMaybeShowRating()
        OGCAnalytics.ogcTrack("onboarding_completed")
    }

    func ogcAcceptUsage() {
        ogcPreferences.ogcStoreUsageConsent()
        ogcShowUsageNotice = false
        ogcMaybeShowRating()
    }

    func ogcRejectUsage() {
        exit(1)
    }

    /// 单一切口：受限操作先经过权益判断；未订阅时保存待续接操作并展示全屏订阅页。
    /// 只有购买/恢复成功分支才会通过 `ogcHandleSubscriptionSuccess` 发出一次性续接事件。
    func ogcRequestAccess(_ ogcAction: OGCPendingAction) -> Bool {
        if ogcSubscription.ogcHasEntitlement {
            return true
        }
        guard ogcPaywall == nil else { return false }
        ogcPendingAction = ogcAction
        ogcPaywall = .ogcGated
        return false
    }

    func ogcPresentMemberCenter() {
        guard ogcPaywall == nil else { return }
        ogcPendingAction = nil
        ogcPaywall = .ogcMemberCenter
    }

    func ogcClosePaywall() {
        ogcPendingAction = nil
        ogcPaywall = nil
        ogcPreferences.ogcStoreOnboardingVersion(ogcConfiguration.ogcBundleVersion)
        ogcSubscription.ogcClearNotice()
        ogcMaybeShowRating()
    }

    func ogcHandleSubscriptionSuccess(ogcContext: OGCSubscriptionContext) {
        switch ogcContext {
        case .ogcOnboarding:
            ogcFinishOnboarding()
        case .ogcMemberCenter, .ogcStartup:
            let ogcAction = ogcPendingAction
            ogcPendingAction = nil
            ogcPaywall = nil
            ogcPreferences.ogcStoreOnboardingVersion(ogcConfiguration.ogcBundleVersion)
            if let ogcAction {
                ogcResumeEvent = OGCResumeEvent(ogcID: UUID(), ogcAction: ogcAction)
            }
            ogcMaybeShowRating()
        }
    }

    func ogcConsumeResumeEvent(_ ogcEvent: OGCResumeEvent) {
        guard ogcResumeEvent?.ogcID == ogcEvent.ogcID else { return }
        ogcResumeEvent = nil
    }

    func ogcMaybeShowRating() {
        guard ogcRootStage == .ogcMain,
              !ogcPreferences.ogcRated,
              !ogcDidShowRatingThisSession,
              !ogcShowUsageNotice,
              ogcPaywall == nil else { return }
        ogcDidShowRatingThisSession = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard let self,
                  self.ogcRootStage == .ogcMain,
                  !self.ogcPreferences.ogcRated,
                  !self.ogcShowUsageNotice,
                  self.ogcPaywall == nil else { return }
            self.ogcShowRating = true
        }
    }

    func ogcRateApp() {
        ogcPreferences.ogcStoreRated()
        ogcShowRating = false
        let ogcScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        if let ogcScene {
            SKStoreReviewController.requestReview(in: ogcScene)
        }
        OGCAnalytics.ogcTrack("rating_requested")
    }

    func ogcDismissRating() {
        ogcShowRating = false
    }

    var ogcUserAgreementDocument: OGCDocumentRequest? {
        guard let ogcURL = ogcConfiguration.ogcUserAgreementURL else { return nil }
        return OGCDocumentRequest(ogcTitle: OGCCopy.ogcUserAgreement, ogcURL: ogcURL, ogcIsLocal: true)
    }

    var ogcPrivacyDocument: OGCDocumentRequest? {
        guard let ogcURL = ogcConfiguration.ogcPrivacyPolicyURL else { return nil }
        return OGCDocumentRequest(ogcTitle: OGCCopy.ogcPrivacy, ogcURL: ogcURL, ogcIsLocal: false)
    }

    var ogcTermsDocument: OGCDocumentRequest? {
        guard let ogcURL = ogcConfiguration.ogcUserAgreementURL else { return nil }
        return OGCDocumentRequest(ogcTitle: OGCCopy.ogcTerms, ogcURL: ogcURL, ogcIsLocal: true)
    }
}
