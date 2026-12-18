// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

enum OGCWeatherLayer: String, CaseIterable, Identifiable, Sendable {
    case ogcPrecipitation
    case ogcTemperature
    case ogcHumidity
    case ogcWind
    case ogcFog
    case ogcFire
    case ogcThunder

    var id: String { rawValue }

    /// 图层浮层按需求固定展示 4 个主要图层。
    static let ogcDisplayed: [OGCWeatherLayer] = [
        .ogcPrecipitation, .ogcTemperature, .ogcHumidity, .ogcWind
    ]

    var ogcTitle: String {
        switch self {
        case .ogcPrecipitation: OGCCopy.ogcWeatherLayerPrecipitation
        case .ogcTemperature: OGCCopy.ogcWeatherLayerTemperature
        case .ogcHumidity: OGCCopy.ogcWeatherLayerHumidity
        case .ogcWind: OGCCopy.ogcWeatherLayerWind
        case .ogcFog: OGCCopy.ogcWeatherLayerFog
        case .ogcFire: OGCCopy.ogcWeatherLayerFire
        case .ogcThunder: OGCCopy.ogcWeatherLayerThunder
        }
    }

    var ogcSymbol: String {
        switch self {
        case .ogcPrecipitation: "cloud.rain.fill"
        case .ogcTemperature: "thermometer.medium"
        case .ogcHumidity: "humidity.fill"
        case .ogcWind: "wind"
        case .ogcFog: "cloud.fog.fill"
        case .ogcFire: "flame.fill"
        case .ogcThunder: "cloud.bolt.fill"
        }
    }
}

struct OGCWeatherAlert: Identifiable, Equatable, Sendable {
    let ogcID: UUID
    var ogcTitle: String
    var ogcType: String
    var ogcLevel: String
    var ogcSummary: String
    var ogcLatitude: Double?
    var ogcLongitude: Double?

    var id: UUID { ogcID }

    init(
        ogcID: UUID = UUID(),
        ogcTitle: String,
        ogcType: String,
        ogcLevel: String,
        ogcSummary: String,
        ogcLatitude: Double? = nil,
        ogcLongitude: Double? = nil
    ) {
        self.ogcID = ogcID
        self.ogcTitle = ogcTitle
        self.ogcType = ogcType
        self.ogcLevel = ogcLevel
        self.ogcSummary = ogcSummary
        self.ogcLatitude = ogcLatitude
        self.ogcLongitude = ogcLongitude
    }
}

struct OGCWeatherPoint: Identifiable, Equatable, Sendable {
    let ogcID: UUID
    var ogcLatitude: Double
    var ogcLongitude: Double
    var ogcTitle: String
    var ogcLevel: String
    var ogcType: String
    var ogcCondition: String

    var id: UUID { ogcID }

    init(
        ogcID: UUID = UUID(),
        ogcLatitude: Double,
        ogcLongitude: Double,
        ogcTitle: String,
        ogcLevel: String,
        ogcType: String,
        ogcCondition: String
    ) {
        self.ogcID = ogcID
        self.ogcLatitude = ogcLatitude
        self.ogcLongitude = ogcLongitude
        self.ogcTitle = ogcTitle
        self.ogcLevel = ogcLevel
        self.ogcType = ogcType
        self.ogcCondition = ogcCondition
    }
}
