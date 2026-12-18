// Architecture: MVIStateMachine
// Layer: Data

import Foundation
import Network

@MainActor
final class OGCNetworkMonitor: ObservableObject {
    @Published private(set) var ogcIsOnline = true

    private let ogcMonitor = NWPathMonitor()
    private let ogcQueue = DispatchQueue(label: "com.tracking.altitude.lunar.network")

    init() {
        ogcMonitor.pathUpdateHandler = { [weak self] ogcPath in
            let ogcOnline = ogcPath.status == .satisfied
            Task { @MainActor [weak self] in
                self?.ogcIsOnline = ogcOnline
            }
        }
        ogcMonitor.start(queue: ogcQueue)
    }

    deinit {
        ogcMonitor.cancel()
    }
}
