// Architecture: MVIStateMachine
// Layer: Data

import Foundation

/// 本地偏好存储。所有写入立即同步落盘，供下次启动的根页选择、须知和订阅门槛使用。
@MainActor
final class OGCAppPreferences {
    private enum OGCKey {
        static let ogcUsageConsent = "ogc.usage.consent"
        static let ogcOnboardingVersion = "ogc.onboarding.version"
        static let ogcEntitlement = "ogc.subscription.entitled"
        static let ogcRated = "ogc.rating.rated"
    }

    static let ogcUsageConsentValue = "userUsage"

    private let ogcDefaults: UserDefaults

    init(ogcDefaults: UserDefaults = .standard) {
        self.ogcDefaults = ogcDefaults
    }

    var ogcUsageConsent: Bool {
        ogcDefaults.string(forKey: OGCKey.ogcUsageConsent) == Self.ogcUsageConsentValue
    }

    func ogcStoreUsageConsent() {
        ogcDefaults.set(Self.ogcUsageConsentValue, forKey: OGCKey.ogcUsageConsent)
        ogcDefaults.synchronize()
    }

    var ogcOnboardingVersion: String {
        ogcDefaults.string(forKey: OGCKey.ogcOnboardingVersion) ?? ""
    }

    func ogcStoreOnboardingVersion(_ ogcVersion: String) {
        ogcDefaults.set(ogcVersion, forKey: OGCKey.ogcOnboardingVersion)
        ogcDefaults.synchronize()
    }

    var ogcEntitlement: Bool {
        ogcDefaults.bool(forKey: OGCKey.ogcEntitlement)
    }

    func ogcStoreEntitlement(_ ogcEntitled: Bool) {
        ogcDefaults.set(ogcEntitled, forKey: OGCKey.ogcEntitlement)
        ogcDefaults.synchronize()
    }

    var ogcRated: Bool {
        ogcDefaults.bool(forKey: OGCKey.ogcRated)
    }

    func ogcStoreRated() {
        ogcDefaults.set(true, forKey: OGCKey.ogcRated)
        ogcDefaults.synchronize()
    }
}
