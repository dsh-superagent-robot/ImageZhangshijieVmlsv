// Architecture: MVIStateMachine
// Layer: Application

import SwiftUI

@main
struct ImageZhangshijieVmlsvApp: App {
    init() {
        #if DEBUG
        let ogcArguments = ProcessInfo.processInfo.arguments
        if ogcArguments.contains("-ogcUITestReset"),
           let ogcDomain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: ogcDomain)
        }
        if ogcArguments.contains("-ogcUITestEntitled") {
            UserDefaults.standard.set(true, forKey: "ogc.subscription.entitled")
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            OGCBootstrapScreen()
        }
    }
}
