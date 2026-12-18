// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

@MainActor
final class OGCWatermarkFlow: ObservableObject {
    @Published var ogcSelectedStyle: Int?
    @Published var ogcPreviewImage: UIImage?
    @Published var ogcPreviewDisplayImage: UIImage?
}

struct OGCWatermarkPanel: View {
    let ogcStyle: OGCWatermarkStyle
    let ogcContent: OGCWatermarkContent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(ogcStyle.ogcLines(ogcContent: ogcContent).enumerated()), id: \.offset) { _, ogcLine in
                Text(ogcLine)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(OGCTheme.ogcPanelOverlay)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

enum OGCWatermarkRoute: Hashable {
    case ogcCamera(Int)
    case ogcPreview
}

struct OGCWatermarkTabView: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @StateObject private var ogcFlow = OGCWatermarkFlow()
    @State private var ogcPath: [OGCWatermarkRoute] = []

    var body: some View {
        NavigationStack(path: $ogcPath) {
            OGCWatermarkListScreen { ogcIndex in
                ogcPath.append(.ogcCamera(ogcIndex))
            }
            .navigationDestination(for: OGCWatermarkRoute.self) { ogcRoute in
                switch ogcRoute {
                case .ogcCamera(let ogcIndex):
                    OGCCameraScreen(
                        ogcStyleIndex: ogcIndex,
                        ogcGoBack: { ogcPath.removeAll() },
                        ogcOpenPreview: { ogcPath.append(.ogcPreview) }
                    )
                case .ogcPreview:
                    OGCPreviewScreen {
                        ogcPath.removeAll()
                    }
                }
            }
        }
        .environmentObject(ogcFlow)
        .onChange(of: ogcPath.count) { ogcCount in
            ogcModel.ogcTabBarHidden = ogcCount > 0
        }
        .onChange(of: ogcModel.ogcResumeEvent) { ogcEvent in
            guard let ogcEvent, case .ogcWatermarkStyle(let ogcIndex) = ogcEvent.ogcAction else { return }
            guard ogcModel.ogcSubscription.ogcHasEntitlement else {
                ogcModel.ogcConsumeResumeEvent(ogcEvent)
                return
            }
            ogcModel.ogcConsumeResumeEvent(ogcEvent)
            ogcFlow.ogcSelectedStyle = ogcIndex
            ogcPath.append(.ogcCamera(ogcIndex))
        }
    }
}

struct OGCWatermarkListScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @EnvironmentObject private var ogcFlow: OGCWatermarkFlow
    @State private var ogcDidTrack = false
    let ogcSelectStyle: (Int) -> Void

    private var ogcContent: OGCWatermarkContent {
        OGCWatermarkContent(
            ogcLatitude: ogcModel.ogcLocation.ogcCoordinate?.latitude,
            ogcLongitude: ogcModel.ogcLocation.ogcCoordinate?.longitude,
            ogcAddress: ogcModel.ogcLocation.ogcAddress,
            ogcDate: Date()
        )
    }

    var body: some View {
        GeometryReader { ogcGeometry in
            let ogcSpacing: CGFloat = 15
            let ogcInset: CGFloat = 15
            let ogcCellWidth = (ogcGeometry.size.width - ogcInset * 2 - ogcSpacing) / 2

            ScrollView {
                LazyVGrid(
                    columns: [
                        GridItem(.fixed(ogcCellWidth), spacing: ogcSpacing),
                        GridItem(.fixed(ogcCellWidth), spacing: ogcSpacing)
                    ],
                    spacing: ogcSpacing
                ) {
                    ForEach(OGCWatermarkStyle.allCases) { ogcStyle in
                        Button {
                            ogcTap(ogcStyle.rawValue)
                        } label: {
                            OGCWatermarkPanel(ogcStyle: ogcStyle, ogcContent: ogcContent)
                                .frame(width: ogcCellWidth, height: 128)
                                .overlay {
                                    if ogcFlow.ogcSelectedStyle != ogcStyle.rawValue {
                                        Rectangle()
                                            .stroke(Color.white, lineWidth: 2)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("watermark_style_\(ogcStyle.rawValue)")
                    }
                }
                .padding(ogcInset)
            }
            .scrollIndicators(.hidden)
        }
        .background(OGCTheme.ogcPanel.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            ogcModel.ogcLocation.ogcStart()
            if !ogcDidTrack {
                ogcDidTrack = true
                OGCAnalytics.ogcTrack("watermark_list_show")
            }
        }
    }

    private func ogcTap(_ ogcIndex: Int) {
        guard ogcModel.ogcRequestAccess(.ogcWatermarkStyle(ogcIndex)) else { return }
        ogcFlow.ogcSelectedStyle = ogcIndex
        ogcSelectStyle(ogcIndex)
    }
}
