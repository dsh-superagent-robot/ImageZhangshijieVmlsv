// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

struct OGCSnapshot: Codable, Equatable, Sendable {
    var ogcRevision: Int
    var ogcRecords: [OGCRecord]

    private enum CodingKeys: String, CodingKey {
        case ogcRevision = "revision"
        case ogcRecords = "records"
    }

    static let ogcEmpty = OGCSnapshot(ogcRevision: 0, ogcRecords: [])
}
