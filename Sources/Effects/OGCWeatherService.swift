// Architecture: MVIStateMachine
// Layer: Effects

import Foundation
import os

/// 天气数据读取。公开端点仅提供实况瓦片与预警；其它图层路径按配置缺省，
/// 缺少路径的图层返回空数据，由界面显示可重试的空态，不伪造数据。
actor OGCWeatherService {
    private let ogcConfiguration: OGCAppConfiguration
    private let ogcRemote: OGCRemoteRecords
    private let ogcLogger = Logger(subsystem: "com.tracking.altitude.lunar", category: "weather")

    init(ogcConfiguration: OGCAppConfiguration, ogcRemote: OGCRemoteRecords = OGCRemoteRecords()) {
        self.ogcConfiguration = ogcConfiguration
        self.ogcRemote = ogcRemote
    }

    func ogcFetchAlerts() async throws -> [OGCWeatherAlert] {
        guard var ogcComponents = ogcConfiguration.ogcWeatherAlertsURL.flatMap({
            URLComponents(url: $0, resolvingAgainstBaseURL: false)
        }) else {
            throw OGCAppError.ogcInvalidEndpoint
        }
        var ogcItems = ogcComponents.queryItems ?? []
        ogcItems.append(URLQueryItem(name: "_", value: "\(Int(Date().timeIntervalSince1970 * 1000))"))
        ogcComponents.queryItems = ogcItems
        guard let ogcURL = ogcComponents.url else { throw OGCAppError.ogcInvalidEndpoint }
        let ogcJSON = try await ogcRemote.ogcFetchJSON(ogcFrom: ogcURL)
        let ogcDictionaries = Self.ogcCollectDictionaries(ogcJSON)
        return ogcDictionaries.compactMap { ogcDictionary in
            let ogcTitle = Self.ogcString(
                ogcDictionary,
                keys: ["title", "alarmTitle", "name", "typeName", "type", "alert"]
            )
            let ogcType = Self.ogcString(ogcDictionary, keys: ["typeName", "type", "category", "signalType"])
            let ogcLevel = Self.ogcString(ogcDictionary, keys: ["levelName", "level", "severity", "signalLevel"])
            let ogcSummary = Self.ogcString(
                ogcDictionary,
                keys: ["content", "description", "summary", "text", "detail"]
            )
            let ogcLatitude = Self.ogcDouble(ogcDictionary, keys: ["lat", "latitude", "y"])
            let ogcLongitude = Self.ogcDouble(ogcDictionary, keys: ["lon", "lng", "longitude", "x"])
            guard let ogcTitle, !ogcTitle.isEmpty else { return nil }
            return OGCWeatherAlert(
                ogcTitle: ogcTitle,
                ogcType: ogcType ?? "天气预警",
                ogcLevel: ogcLevel ?? "",
                ogcSummary: ogcSummary ?? "",
                ogcLatitude: ogcLatitude,
                ogcLongitude: ogcLongitude
            )
        }
    }

    func ogcFetchPoints(ogcLayer: OGCWeatherLayer) async throws -> [OGCWeatherPoint] {
        guard let ogcBaseURL = ogcConfiguration.ogcWeatherLayerURLs[ogcLayer.rawValue] else {
            return []
        }
        guard var ogcComponents = URLComponents(url: ogcBaseURL, resolvingAgainstBaseURL: false) else {
            throw OGCAppError.ogcInvalidEndpoint
        }
        var ogcItems = ogcComponents.queryItems ?? []
        if ogcLayer == .ogcPrecipitation {
            ogcItems.append(URLQueryItem(name: "callback", value: "webgisDot"))
        }
        ogcItems.append(URLQueryItem(name: "_", value: "\(Int(Date().timeIntervalSince1970 * 1000))"))
        ogcComponents.queryItems = ogcItems
        guard let ogcURL = ogcComponents.url else { throw OGCAppError.ogcInvalidEndpoint }
        let ogcJSON = try await ogcRemote.ogcFetchJSON(ogcFrom: ogcURL)
        let ogcDictionaries = Self.ogcCollectDictionaries(ogcJSON)
        return ogcDictionaries.prefix(80).compactMap { ogcDictionary in
            guard let ogcLatitude = Self.ogcDouble(ogcDictionary, keys: ["lat", "latitude", "y"]),
                  let ogcLongitude = Self.ogcDouble(ogcDictionary, keys: ["lon", "lng", "longitude", "x"]),
                  (-90...90).contains(ogcLatitude),
                  (-180...180).contains(ogcLongitude) else {
                return nil
            }
            let ogcLevel = Self.ogcString(ogcDictionary, keys: ["level", "intensity", "grade"]) ?? "1"
            let ogcType = Self.ogcString(ogcDictionary, keys: ["type", "typeName", "weather"]) ?? ogcLayer.ogcTitle
            let ogcCondition = Self.ogcString(
                ogcDictionary,
                keys: ["weather", "condition", "text", "desc"]
            ) ?? ogcLayer.ogcTitle
            return OGCWeatherPoint(
                ogcLatitude: ogcLatitude,
                ogcLongitude: ogcLongitude,
                ogcTitle: ogcCondition,
                ogcLevel: ogcLevel,
                ogcType: ogcType,
                ogcCondition: ogcCondition
            )
        }
    }

    private static func ogcCollectDictionaries(_ ogcValue: Any, ogcDepth: Int = 0) -> [[String: Any]] {
        guard ogcDepth < 10 else { return [] }
        if let ogcDictionary = ogcValue as? [String: Any] {
            var ogcResult: [[String: Any]] = [ogcDictionary]
            for ogcChild in ogcDictionary.values {
                ogcResult.append(contentsOf: ogcCollectDictionaries(ogcChild, ogcDepth: ogcDepth + 1))
            }
            return ogcResult
        }
        if let ogcArray = ogcValue as? [Any] {
            return ogcArray.flatMap { ogcCollectDictionaries($0, ogcDepth: ogcDepth + 1) }
        }
        return []
    }

    private static func ogcString(_ ogcDictionary: [String: Any], keys: [String]) -> String? {
        for ogcKey in keys {
            if let ogcValue = ogcDictionary[ogcKey] as? String, !ogcValue.isEmpty {
                return ogcValue
            }
            if let ogcValue = ogcDictionary[ogcKey] as? NSNumber {
                return ogcValue.stringValue
            }
        }
        return nil
    }

    private static func ogcDouble(_ ogcDictionary: [String: Any], keys: [String]) -> Double? {
        for ogcKey in keys {
            if let ogcValue = ogcDictionary[ogcKey] as? NSNumber {
                return ogcValue.doubleValue
            }
            if let ogcValue = ogcDictionary[ogcKey] as? String, let ogcParsed = Double(ogcValue) {
                return ogcParsed
            }
        }
        return nil
    }
}
