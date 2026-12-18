// Architecture: MVIStateMachine
// Layer: Data

import Foundation
import os

/// 页面展示事件只在页签/页面首次进入时上报一次。没有匹配的第三方统计接入文档，
/// 因此使用系统日志作为可静态核对的本地事件出口，不接入未授权的第三方 SDK。
enum OGCAnalytics {
    private static let ogcLogger = Logger(subsystem: "com.tracking.altitude.lunar", category: "analytics")

    static func ogcTrack(_ ogcEvent: String) {
        ogcLogger.info("event=\(ogcEvent, privacy: .public)")
    }
}
