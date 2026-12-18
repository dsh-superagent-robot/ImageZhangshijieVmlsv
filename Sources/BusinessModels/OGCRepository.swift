// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

protocol OGCRepository: Sendable {
    func ogcLoad() async throws -> OGCSnapshot
    func ogcCommit(_ ogcCandidate: OGCSnapshot, ogcExpected ogcRevision: Int) async throws -> OGCSnapshot
}
