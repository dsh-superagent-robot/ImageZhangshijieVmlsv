// Architecture: MVIStateMachine
// Layer: Presentation

import Foundation

enum OGCWorkspacePhase: Equatable {
    case ogcWaiting
    case ogcLoading
    case ogcReady(OGCSnapshot)
    case ogcWriting(OGCSnapshot)
    case ogcLoadFailed(String, ogcPrevious: OGCSnapshot?)

    var ogcSnapshot: OGCSnapshot? {
        switch self {
        case .ogcReady(let ogcValue), .ogcWriting(let ogcValue):
            ogcValue
        case .ogcLoadFailed(_, let ogcPrevious):
            ogcPrevious
        case .ogcWaiting, .ogcLoading:
            nil
        }
    }

    var ogcBusy: Bool {
        switch self {
        case .ogcLoading, .ogcWriting:
            true
        default:
            false
        }
    }
}
