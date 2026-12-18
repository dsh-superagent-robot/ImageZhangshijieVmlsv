// Architecture: MVIStateMachine
// Layer: Application

import Foundation

enum OGCAssembly {
    static func ogcMake(ogcUrl: URL) throws -> any OGCFeatureAPI {
        try ogcMake(ogcRepository: OGCFileStorage(ogcUrl: ogcUrl))
    }

    static func ogcMake(ogcRepository: any OGCRepository) throws -> any OGCFeatureAPI {
        OGCFeature(ogcRepository: ogcRepository)
    }
}
