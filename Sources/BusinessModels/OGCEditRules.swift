// Architecture: MVIStateMachine
// Layer: Domain

import Foundation

enum OGCEditRules {
    static func ogcValidate(_ ogcSnapshot: OGCSnapshot) throws {
        guard ogcSnapshot.ogcRevision >= 0 else { throw OGCAppError.ogcCorruptData }
        guard Set(ogcSnapshot.ogcRecords.map(\.ogcID)).count == ogcSnapshot.ogcRecords.count else {
            throw OGCAppError.ogcDuplicateID
        }
        guard ogcSnapshot.ogcRecords.allSatisfy({
            $0.ogcDuration >= 0
                && $0.ogcPressureData.count <= 100
                && $0.ogcAltitudeData.count <= 100
        }) else { throw OGCAppError.ogcCorruptData }
    }

    static func ogcApply(_ ogcChange: OGCChange, ogcTo ogcSource: OGCSnapshot) throws -> OGCSnapshot {
        try ogcValidate(ogcSource)
        var ogcNext = ogcSource
        switch ogcChange {
        case .ogcSave(let ogcRecord):
            guard ogcRecord.ogcDuration >= 0 else { throw OGCAppError.ogcCorruptData }
            if let ogcIndex = ogcNext.ogcRecords.firstIndex(where: { $0.ogcID == ogcRecord.ogcID }) {
                ogcNext.ogcRecords[ogcIndex] = ogcRecord
            } else {
                ogcNext.ogcRecords.append(ogcRecord)
            }
        case .ogcDelete(let ogcID):
            guard ogcNext.ogcRecords.contains(where: { $0.ogcID == ogcID }) else {
                throw OGCAppError.ogcNotFound
            }
            ogcNext.ogcRecords.removeAll { $0.ogcID == ogcID }
        }
        return ogcNext
    }
}
