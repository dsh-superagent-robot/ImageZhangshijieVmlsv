// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCBootstrapScreen: View {
    @State private var ogcModel: OGCApplicationModel?
    @State private var ogcError: String?

    var body: some View {
        Group {
            if let ogcModel {
                OGCRootScreen()
                    .environmentObject(ogcModel)
                    .environmentObject(ogcModel.ogcSubscription)
            } else if let ogcError {
                VStack(spacing: 16) {
                    Text(ogcError)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Button(OGCCopy.ogcRetry) {
                        ogcPrepare()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(OGCTheme.ogcBackground.ignoresSafeArea())
            } else {
                ProgressView(OGCCopy.ogcLoading)
                    .tint(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(OGCTheme.ogcBackground.ignoresSafeArea())
            }
        }
        .task {
            guard ogcModel == nil else { return }
            ogcPrepare()
        }
    }

    private func ogcPrepare() {
        ogcError = nil
        do {
            let ogcSupport = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let ogcIdentity = Bundle.main.bundleIdentifier ?? "ImageZhangshijieVmlsv"
            let ogcFolder = ogcSupport.appendingPathComponent(ogcIdentity, isDirectory: true)
            let ogcUrl = ogcFolder.appendingPathComponent("sensor_records.json")
            let ogcFeature = try OGCAssembly.ogcMake(ogcUrl: ogcUrl)
            let ogcConfiguration = OGCAppConfiguration.ogcLoad()
            ogcModel = OGCApplicationModel(
                ogcFeature: ogcFeature,
                ogcConfiguration: ogcConfiguration
            )
        } catch {
            ogcError = "初始化失败：\(error.localizedDescription)"
        }
    }
}
