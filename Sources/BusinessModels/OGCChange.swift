// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

enum OGCChange: Codable, Equatable, Sendable {
    case ogcSave(OGCRecord)
    case ogcDelete(UUID)

    private enum CodingKeys: String, CodingKey {
        case ogcSave = "save"
        case ogcDelete = "delete"
    }
}
