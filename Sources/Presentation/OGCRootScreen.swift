// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCRootScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel

    var body: some View {
        ZStack {
            switch ogcModel.ogcRootStage {
            case .ogcSplash:
                OGCSplashScreen()
            case .ogcOnboarding:
                OGCOboardingScreen()
            case .ogcMain:
                OGCMainTabScreen()
            }

            if ogcModel.ogcShowUsageNotice {
                OGCUsageNotice()
            }

            if ogcModel.ogcShowRating {
                OGCRatingPanel()
            }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(item: $ogcModel.ogcPaywall) { ogcPaywall in
            OGCSubscriptionScreen(ogcContext: ogcPaywall.ogcSubscriptionContext)
                .environmentObject(ogcModel)
                .environmentObject(ogcModel.ogcSubscription)
        }
        .task {
            await ogcModel.ogcRunStartup()
        }
        .onChange(of: ogcModel.ogcRootStage) { _ in
            ogcModel.ogcMaybeShowRating()
        }
        .onChange(of: ogcModel.ogcShowUsageNotice) { _ in
            ogcModel.ogcMaybeShowRating()
        }
        .onChange(of: ogcModel.ogcPaywall) { _ in
            ogcModel.ogcMaybeShowRating()
        }
    }
}
