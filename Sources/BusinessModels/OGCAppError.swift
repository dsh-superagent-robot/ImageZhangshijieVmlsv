// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

enum OGCAppError: Error, LocalizedError, Equatable {
    case ogcEmptyTitle
    case ogcDuplicateID
    case ogcNotFound
    case ogcConflict
    case ogcCorruptData
    case ogcBusy
    case ogcSaveFailed
    case ogcInvalidEndpoint

    var errorDescription: String? {
        switch self {
        case .ogcEmptyTitle:
            "请填写名称"
        case .ogcDuplicateID:
            "数据标识重复"
        case .ogcNotFound:
            "记录已不存在"
        case .ogcConflict:
            "数据已更新，请刷新后重试"
        case .ogcCorruptData:
            "无法读取保存的数据"
        case .ogcBusy:
            "操作进行中，请稍后重试"
        case .ogcSaveFailed:
            "保存历史记录失败"
        case .ogcInvalidEndpoint:
            "数据地址无效"
        }
    }
}
