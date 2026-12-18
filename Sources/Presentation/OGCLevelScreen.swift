// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCLevelScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @StateObject private var ogcMotion = OGCMotionService()
    @State private var ogcDidTrack = false

    private func ogcFormatDegrees(_ ogcRadians: Double) -> String {
        let ogcDegrees = ogcRadians * 180.0 / .pi
        return String(format: "%.1f", ogcDegrees)
    }

    var body: some View {
        GeometryReader { ogcGeometry in
            ZStack {
                OGCTheme.ogcBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Text("\(OGCCopy.ogcLevelPitch) \(ogcFormatDegrees(ogcMotion.ogcPitch))°")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Text("\(OGCCopy.ogcLevelRoll) \(ogcFormatDegrees(ogcMotion.ogcRoll))°")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .padding(.horizontal, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(OGCTheme.ogcPanel)
                    )
                    .padding(.top, 27)
                    .padding(.horizontal, 16)

                    Spacer()

                    let ogcDiameter = max(80, min(ogcGeometry.size.width - 48, 340))
                    OGCLevelDisk(
                        ogcDiameter: ogcDiameter,
                        ogcPitch: ogcMotion.ogcPitch,
                        ogcRoll: ogcMotion.ogcRoll
                    )
                    .frame(width: ogcDiameter, height: ogcDiameter)

                    Spacer()
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            ogcMotion.ogcStart()
            if !ogcDidTrack {
                ogcDidTrack = true
                OGCAnalytics.ogcTrack("level_show")
            }
        }
        .onDisappear {
            ogcMotion.ogcStop()
        }
    }
}

private struct OGCLevelDisk: View {
    let ogcDiameter: CGFloat
    let ogcPitch: Double
    let ogcRoll: Double

    private var ogcHalf: CGFloat { ogcDiameter * 0.5 }

    private var ogcTranslation: CGSize {
        let ogcTX = max(-ogcHalf, min(ogcHalf, 2 * ogcHalf * CGFloat(ogcRoll)))
        let ogcTY = max(-ogcHalf, min(ogcHalf, 2 * ogcHalf * CGFloat(ogcPitch)))
        return CGSize(width: ogcTX, height: ogcTY)
    }

    private var ogcBubbleColor: Color {
        let ogcDistance = sqrt(
            ogcTranslation.width * ogcTranslation.width
                + ogcTranslation.height * ogcTranslation.height
        )
        if ogcDistance < 5.0 {
            return Color.green.opacity(0.7)
        }
        let ogcRatio = min(Double(ogcDistance / (ogcHalf * 0.8)), 1.0)
        let ogcRed = 0.7 + 0.3 * ogcRatio
        return Color(red: ogcRed, green: 0.2, blue: 0.2).opacity(0.7)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(OGCTheme.ogcPanelDeep)
            Circle()
                .stroke(Color.white.opacity(0.5), lineWidth: 1.5)
                .padding(18)
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                .padding(4)
            OGCLevelCenterMark()
                .frame(width: 16, height: 16)
            Circle()
                .fill(ogcBubbleColor)
                .frame(width: 34, height: 34)
                .offset(ogcTranslation)
        }
        .clipShape(Circle())
    }
}

private struct OGCLevelCenterMark: View {
    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color.white.opacity(0.75))
                .frame(width: 16, height: 1.5)
            Rectangle()
                .fill(Color.white.opacity(0.75))
                .frame(width: 1.5, height: 16)
        }
    }
}
