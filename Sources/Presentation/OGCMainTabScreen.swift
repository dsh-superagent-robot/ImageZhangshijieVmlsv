// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCMainTabScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $ogcModel.ogcSelectedTab) {
                OGCCompassTabView()
                    .tabItem { Text(OGCCopy.ogcTabCompass) }
                    .tag(0)

                OGCLevelScreen()
                    .tabItem { Text(OGCCopy.ogcTabLevel) }
                    .tag(1)

                OGCSensorTabView()
                    .tabItem { Text(OGCCopy.ogcTabTimer) }
                    .tag(2)

                OGCWeatherMapScreen()
                    .tabItem { Text(OGCCopy.ogcTabWeather) }
                    .tag(3)

                OGCWatermarkTabView()
                    .tabItem { Text(OGCCopy.ogcTabWatermark) }
                    .tag(4)
            }
            .toolbar(.hidden, for: .tabBar)
            .tint(.white)

            if !ogcModel.ogcTabBarHidden {
                OGCTabBar(ogcSelected: ogcModel.ogcSelectedTab) { ogcIndex in
                    ogcModel.ogcSelectedTab = ogcIndex
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: ogcModel.ogcTabBarHidden)
    }
}

struct OGCTabBar: View {
    let ogcSelected: Int
    let ogcSelect: (Int) -> Void

    private let ogcTitles = [
        OGCCopy.ogcTabCompass,
        OGCCopy.ogcTabLevel,
        OGCCopy.ogcTabTimer,
        OGCCopy.ogcTabWeather,
        OGCCopy.ogcTabWatermark
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { ogcIndex in
                Button {
                    ogcSelect(ogcIndex)
                } label: {
                    VStack(spacing: 3) {
                        OGCTabIcon(ogcIndex: ogcIndex, ogcIsSelected: ogcIndex == ogcSelected)
                            .frame(width: 25, height: 25)
                        Text(ogcTitles[ogcIndex])
                            .font(.system(size: 12))
                            .foregroundStyle(ogcIndex == ogcSelected ? .white : Color(uiColor: .systemGray))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 7)
                    .padding(.bottom, 5)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab_\(ogcIndex)")
                .accessibilityLabel(ogcTitles[ogcIndex])
                .accessibilityAddTraits(ogcIndex == ogcSelected ? .isSelected : [])
            }
        }
        .background {
            OGCTheme.ogcPanel
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

private struct OGCTabIcon: View {
    let ogcIndex: Int
    let ogcIsSelected: Bool

    var body: some View {
        if let ogcImage = UIImage(named: "bar_\(ogcIndex)_\(ogcIsSelected ? 1 : 0)") {
            Image(uiImage: ogcImage)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
        } else {
            Image(systemName: ogcFallbackSymbol)
                .resizable()
                .scaledToFit()
                .foregroundStyle(ogcIsSelected ? .white : Color(uiColor: .systemGray))
        }
    }

    private var ogcFallbackSymbol: String {
        switch ogcIndex {
        case 0: "location.north.circle"
        case 1: "circle.circle"
        case 2: "timer"
        case 3: "map"
        default: "camera"
        }
    }
}
