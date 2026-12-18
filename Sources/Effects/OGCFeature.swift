// Architecture: MVIStateMachine
// Layer: Effects

import Foundation

actor OGCFeature: OGCFeatureAPI {
    private let ogcRepository: any OGCRepository
    private var ogcPhase: OGCPagePhase = .ogcReady

    init(ogcRepository: any OGCRepository) {
        self.ogcRepository = ogcRepository
    }

    func ogcLoad() async throws -> OGCSnapshot {
        try await ogcRepository.ogcLoad()
    }

    func ogcChange(_ ogcCommand: OGCChange) async throws -> OGCSnapshot {
        guard case .ogcReady = ogcPhase else { throw OGCAppError.ogcBusy }
        ogcPhase = .ogcCommitting
        defer { ogcPhase = .ogcReady }
        let ogcCurrent = try await ogcRepository.ogcLoad()
        let ogcProposed = try OGCPageTransition.ogcReduce(ogcCommand, ogcFrom: ogcCurrent)
        return try await ogcRepository.ogcCommit(ogcProposed, ogcExpected: ogcCurrent.ogcRevision)
    }
}
