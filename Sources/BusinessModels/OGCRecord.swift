// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

/// 一次气压/海拔记录。字段语义与需求文档 §8.5 保持一致。
struct OGCRecord: Codable, Equatable, Identifiable, Sendable {
    let ogcID: UUID
    var ogcStartTime: Date
    var ogcDuration: TimeInterval
    var ogcPressureData: [Double]
    var ogcAltitudeData: [Double]

    var id: UUID { ogcID }

    private enum CodingKeys: String, CodingKey {
        case ogcID = "id"
        case ogcStartTime = "startTime"
        case ogcDuration = "duration"
        case ogcPressureData = "pressureData"
        case ogcAltitudeData = "altitudeData"
    }

    init(
        ogcID: UUID = UUID(),
        ogcStartTime: Date,
        ogcDuration: TimeInterval,
        ogcPressureData: [Double],
        ogcAltitudeData: [Double]
    ) {
        self.ogcID = ogcID
        self.ogcStartTime = ogcStartTime
        self.ogcDuration = ogcDuration
        self.ogcPressureData = ogcPressureData
        self.ogcAltitudeData = ogcAltitudeData
    }

    var ogcFormattedTitle: String {
        let ogcFormatter = DateFormatter()
        ogcFormatter.locale = Locale(identifier: "zh_CN")
        ogcFormatter.calendar = Calendar(identifier: .gregorian)
        ogcFormatter.dateFormat = "yyyy.MM.dd  HH:mm"
        return ogcFormatter.string(from: ogcStartTime)
    }

    var ogcFormattedDuration: String {
        OGCDurationFormatter.ogcFormat(ogcDuration)
    }
}

enum OGCDurationFormatter {
    static func ogcFormat(_ elapsed: TimeInterval) -> String {
        let ogcClamped = max(0, elapsed)
        let ogcHours = Int(ogcClamped / 3600)
        let ogcMinutes = Int((ogcClamped.truncatingRemainder(dividingBy: 3600)) / 60)
        let ogcSeconds = Int(ogcClamped.truncatingRemainder(dividingBy: 60))
        let ogcMilliseconds = Int((ogcClamped - floor(ogcClamped)) * 1000)
        return String(
            format: "%02d:%02d:%02d.%03d",
            ogcHours,
            ogcMinutes,
            ogcSeconds,
            ogcMilliseconds
        )
    }
}
