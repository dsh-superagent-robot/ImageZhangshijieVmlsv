// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

enum OGCWatermarkStyle: Int, CaseIterable, Identifiable, Sendable {
    case ogcStyle0 = 0
    case ogcStyle1
    case ogcStyle2
    case ogcStyle3
    case ogcStyle4
    case ogcStyle5
    case ogcStyle6
    case ogcStyle7

    var id: Int { rawValue }

    var ogcTitle: String { "水印样式 \(rawValue + 1)" }

    func ogcLines(ogcContent: OGCWatermarkContent) -> [String] {
        let ogcLatitude = ogcContent.ogcLatitudeText
        let ogcLongitude = ogcContent.ogcLongitudeText
        let ogcAddress = ogcContent.ogcAddressText
        switch self {
        case .ogcStyle0:
            return [
                "\(OGCCopy.ogcWatermarkLatitude): \(ogcLatitude)",
                "\(OGCCopy.ogcWatermarkLongitude): \(ogcLongitude)",
                ogcAddress
            ]
        case .ogcStyle1:
            return [
                "\(OGCCopy.ogcWatermarkDate)\(ogcContent.ogcDateText)",
                "\(OGCCopy.ogcWatermarkTime)\(ogcContent.ogcTimeText)",
                "\(OGCCopy.ogcWatermarkLocationPrefix)\(OGCCopy.ogcWatermarkLocationSample.replacingOccurrences(of: "地点：", with: ""))"
            ]
        case .ogcStyle2:
            return [OGCCopy.ogcWatermarkCloudy, ogcAddress]
        case .ogcStyle3:
            return [ogcAddress]
        case .ogcStyle4:
            return [OGCCopy.ogcWatermarkCloudy]
        case .ogcStyle5:
            return [
                "\(OGCCopy.ogcWatermarkWeatherPrefix)\(OGCCopy.ogcWatermarkCloudy)",
                "\(OGCCopy.ogcWatermarkTemperaturePrefix)\(OGCCopy.ogcWatermarkPlaceholderTemperature)",
                "\(OGCCopy.ogcWatermarkWindPrefix)\(OGCCopy.ogcWatermarkWindNorth)",
                "\(OGCCopy.ogcWatermarkLocationPrefix)\(ogcAddress)"
            ]
        case .ogcStyle6:
            return [OGCCopy.ogcWatermarkSunny, OGCCopy.ogcWatermarkLocationSample2]
        case .ogcStyle7:
            return [
                "\(OGCCopy.ogcWatermarkLatitude): \(ogcLatitude)",
                "\(OGCCopy.ogcWatermarkLongitude): \(ogcLongitude)"
            ]
        }
    }
}

struct OGCWatermarkContent {
    var ogcLatitude: Double?
    var ogcLongitude: Double?
    var ogcAddress: String?
    var ogcDate: Date

    init(
        ogcLatitude: Double? = nil,
        ogcLongitude: Double? = nil,
        ogcAddress: String? = nil,
        ogcDate: Date = Date()
    ) {
        self.ogcLatitude = ogcLatitude
        self.ogcLongitude = ogcLongitude
        self.ogcAddress = ogcAddress
        self.ogcDate = ogcDate
    }

    var ogcLatitudeText: String {
        guard let ogcLatitude else { return OGCCopy.ogcWatermarkPlaceholderCoordinate }
        return String(format: "%.2f°", ogcLatitude)
    }

    var ogcLongitudeText: String {
        guard let ogcLongitude else { return OGCCopy.ogcWatermarkPlaceholderCoordinate }
        return String(format: "%.2f°", ogcLongitude)
    }

    var ogcAddressText: String {
        guard let ogcAddress else { return OGCCopy.ogcWatermarkDistrict }
        if ogcAddress == OGCCopy.ogcCompassUnknown || ogcAddress.isEmpty {
            return OGCCopy.ogcWatermarkDistrict
        }
        return ogcAddress
    }

    var ogcDateText: String {
        let ogcFormatter = DateFormatter()
        ogcFormatter.locale = Locale(identifier: "zh_CN")
        ogcFormatter.dateFormat = "yyyy.MM.dd"
        return ogcFormatter.string(from: ogcDate)
    }

    var ogcTimeText: String {
        let ogcFormatter = DateFormatter()
        ogcFormatter.locale = Locale(identifier: "zh_CN")
        ogcFormatter.dateFormat = "HH:mm"
        return ogcFormatter.string(from: ogcDate)
    }
}
