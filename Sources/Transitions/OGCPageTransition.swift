// Architecture: MVIStateMachine
// Layer: Transitions

import Foundation

struct OGCPageTransition {
    static func ogcReduce(_ ogcCommand: OGCChange, ogcFrom ogcState: OGCSnapshot) throws -> OGCSnapshot {
        try OGCEditRules.ogcApply(ogcCommand, ogcTo: ogcState)
    }
}
