// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

/// 从 Info.plist 读取的运行期配置。凭据类数据不在源码中硬编码。
struct OGCAppConfiguration: Sendable {
    let ogcBundleVersion: String
    let ogcPrivacyPolicyURL: URL?
    let ogcUserAgreementURL: URL?
    let ogcUserAgreementTitle: String
    let ogcWeatherAlertsURL: URL?
    let ogcWeatherRadarURL: URL?
    let ogcWeatherTileURL: URL?
    let ogcWeatherLayerBaseURL: URL?
    let ogcWeatherLayerURLs: [String: URL]
    let ogcWeeklyProductID: String
    let ogcYearlyProductID: String
    let ogcWeeklyFallbackPrice: String
    let ogcYearlyFallbackPrice: String
    let ogcWeeklyTrialDays: Int

    static func ogcLoad(ogcBundle: Bundle = .main) -> OGCAppConfiguration {
        let ogcInfo = ogcBundle.infoDictionary ?? [:]
        let ogcVersion = ogcInfo["CFBundleShortVersionString"] as? String ?? "1.0.0"

        let ogcPrivacy = (ogcInfo["OGCPrivacyPolicyURL"] as? String).flatMap(URL.init(string:))
        let ogcAgreementURL = ogcBundle.url(forResource: "UserAgreement", withExtension: "html")
        let ogcLayerURLKeys: [String: String] = [
            "ogcPrecipitation": "OGCWeatherRadarURL",
            "ogcTemperature": "OGCWeatherLayerTemperatureURL",
            "ogcHumidity": "OGCWeatherLayerHumidityURL",
            "ogcWind": "OGCWeatherLayerWindURL",
            "ogcFog": "OGCWeatherLayerFogURL",
            "ogcFire": "OGCWeatherLayerFireURL",
            "ogcThunder": "OGCWeatherLayerThunderURL"
        ]
        var ogcLayerURLs: [String: URL] = [:]
        for (ogcLayerKey, ogcInfoKey) in ogcLayerURLKeys {
            if let ogcValue = ogcInfo[ogcInfoKey] as? String,
               !ogcValue.isEmpty,
               let ogcURL = URL(string: ogcValue) {
                ogcLayerURLs[ogcLayerKey] = ogcURL
            }
        }

        return OGCAppConfiguration(
            ogcBundleVersion: ogcVersion,
            ogcPrivacyPolicyURL: ogcPrivacy,
            ogcUserAgreementURL: ogcAgreementURL,
            ogcUserAgreementTitle: "用户协议",
            ogcWeatherAlertsURL: (ogcInfo["OGCWeatherAlertsURL"] as? String).flatMap(URL.init(string:)),
            ogcWeatherRadarURL: (ogcInfo["OGCWeatherRadarURL"] as? String).flatMap(URL.init(string:)),
            ogcWeatherTileURL: (ogcInfo["OGCWeatherTileURL"] as? String).flatMap(URL.init(string:)),
            ogcWeatherLayerBaseURL: (ogcInfo["OGCWeatherLayerBaseURL"] as? String).flatMap(URL.init(string:)),
            ogcWeatherLayerURLs: ogcLayerURLs,
            ogcWeeklyProductID: ogcInfo["OGCWeeklyProductID"] as? String
                ?? "com.tracking.altitude.lunar.week.sj",
            ogcYearlyProductID: ogcInfo["OGCYearlyProductID"] as? String
                ?? "com.tracking.altitude.lunar.year.sj",
            ogcWeeklyFallbackPrice: ogcInfo["OGCWeeklyFallbackPrice"] as? String ?? "$7.99",
            ogcYearlyFallbackPrice: ogcInfo["OGCYearlyFallbackPrice"] as? String ?? "$39.99",
            ogcWeeklyTrialDays: ogcInfo["OGCWeeklyTrialDays"] as? Int ?? 3
        )
    }
}

struct OGCDocumentRequest: Identifiable, Equatable {
    let ogcTitle: String
    let ogcURL: URL
    let ogcIsLocal: Bool

    var id: String { "\(ogcTitle)|\(ogcURL.absoluteString)|\(ogcIsLocal)" }

    static func == (ogcLhs: OGCDocumentRequest, ogcRhs: OGCDocumentRequest) -> Bool {
        ogcLhs.id == ogcRhs.id
    }
}
