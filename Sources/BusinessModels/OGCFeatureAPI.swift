// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

protocol OGCFeatureAPI: Sendable {
    func ogcLoad() async throws -> OGCSnapshot
    func ogcChange(_ ogcCommand: OGCChange) async throws -> OGCSnapshot
}
