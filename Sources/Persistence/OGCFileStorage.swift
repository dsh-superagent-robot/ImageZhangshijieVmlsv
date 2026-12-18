// Architecture: MVIStateMachine
// Layer: Data

import Foundation

actor OGCFileStorage: OGCRepository {
    private let ogcUrl: URL
    private var ogcCached: OGCSnapshot?
    private let ogcEncoder: JSONEncoder
    private let ogcDecoder: JSONDecoder

    init(ogcUrl: URL) {
        self.ogcUrl = ogcUrl
        let ogcEncoder = JSONEncoder()
        ogcEncoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        ogcEncoder.dateEncodingStrategy = .iso8601
        self.ogcEncoder = ogcEncoder
        let ogcDecoder = JSONDecoder()
        ogcDecoder.dateDecodingStrategy = .iso8601
        self.ogcDecoder = ogcDecoder
    }

    func ogcLoad() throws -> OGCSnapshot {
        if let ogcCached { return ogcCached }
        guard FileManager.default.fileExists(atPath: ogcUrl.path) else {
            ogcCached = .ogcEmpty
            return .ogcEmpty
        }
        let ogcData = try Data(contentsOf: ogcUrl)
        let ogcEnvelope = try ogcDecoder.decode(OGCDiskEnvelope.self, from: ogcData)
        guard ogcEnvelope.ogcSchemaVersion == 1 else { throw OGCAppError.ogcCorruptData }
        try OGCEditRules.ogcValidate(ogcEnvelope.ogcSnapshot)
        ogcCached = ogcEnvelope.ogcSnapshot
        return ogcEnvelope.ogcSnapshot
    }

    func ogcCommit(_ ogcCandidate: OGCSnapshot, ogcExpected ogcRevision: Int) throws -> OGCSnapshot {
        let ogcSaved = try ogcLoad()
        guard ogcSaved.ogcRevision == ogcRevision,
              ogcCandidate.ogcRevision == ogcRevision,
              ogcRevision < Int.max else { throw OGCAppError.ogcConflict }
        try OGCEditRules.ogcValidate(ogcCandidate)
        var ogcNext = ogcCandidate
        ogcNext.ogcRevision += 1
        let ogcPayload = try ogcEncoder.encode(
            OGCDiskEnvelope(ogcSchemaVersion: 1, ogcSnapshot: ogcNext)
        )
        try FileManager.default.createDirectory(
            at: ogcUrl.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try ogcPayload.write(to: ogcUrl, options: .atomic)
        ogcCached = ogcNext
        return ogcNext
    }
}
