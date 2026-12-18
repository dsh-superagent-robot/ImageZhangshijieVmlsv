// Architecture: MVIStateMachine
// Layer: Data

import Foundation

struct OGCDiskEnvelope: Codable, Sendable {
    let ogcSchemaVersion: Int
    let ogcSnapshot: OGCSnapshot

    private enum CodingKeys: String, CodingKey {
        case ogcSchemaVersion = "schemaVersion"
        case ogcSnapshot = "snapshot"
    }
}
