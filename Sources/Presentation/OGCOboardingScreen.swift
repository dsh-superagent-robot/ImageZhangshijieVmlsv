// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCOboardingScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @State private var ogcPage = 0

    var body: some View {
        ZStack {
            OGCTheme.ogcBackground.ignoresSafeArea()

            TabView(selection: $ogcPage) {
                OGCOboardingFeaturePage(
                    ogcTitle: OGCCopy.ogcGuidePage1Title,
                    ogcBody: OGCCopy.ogcGuidePage1Body,
                    ogcHero: AnyView(OGCCompassOnboardingHero())
                )
                .tag(0)

                OGCOboardingFeaturePage(
                    ogcTitle: OGCCopy.ogcGuidePage3Title,
                    ogcBody: OGCCopy.ogcGuidePage3Body,
                    ogcHero: AnyView(OGCWatermarkOnboardingHero())
                )
                .tag(1)

                OGCSubscriptionContent(ogcContext: .ogcOnboarding)
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.28), value: ogcPage)

            VStack(spacing: 0) {
                OGCOboardingIndicator(ogcPage: ogcPage)
                    .padding(.top, 10)
                Spacer()
                if ogcPage < 2 {
                    Button {
                        ogcAdvance()
                    } label: {
                        Text(OGCCopy.ogcGuideContinue)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .background(OGCTheme.ogcPanel)
                    .clipShape(RoundedRectangle(cornerRadius: 0.5))
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)
                    .accessibilityIdentifier("onboarding_continue")
                }
            }
            .padding(.horizontal, 0)
        }
        .onAppear {
            OGCAnalytics.ogcTrack("onboarding_first_show")
        }
    }

    private func ogcAdvance() {
        guard ogcPage < 2 else { return }
        withAnimation(.easeInOut(duration: 0.28)) {
            ogcPage += 1
        }
        OGCAnalytics.ogcTrack("onboarding_page_\(ogcPage + 1)_show")
    }
}

private struct OGCOboardingFeaturePage: View {
    let ogcTitle: String
    let ogcBody: String
    let ogcHero: AnyView

    var body: some View {
        GeometryReader { ogcGeometry in
            VStack(spacing: 18) {
                Spacer(minLength: 56)
                ogcHero
                    .frame(height: min(max(ogcGeometry.size.height * 0.36, 210), 330))
                    .padding(.horizontal, 24)

                VStack(spacing: 10) {
                    Text(ogcTitle)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Text(ogcBody)
                        .font(.system(size: 16))
                        .foregroundStyle(OGCTheme.ogcMuted)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
                .padding(.horizontal, 32)

                Spacer(minLength: 96)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct OGCOboardingIndicator: View {
    let ogcPage: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { ogcIndex in
                Capsule(style: .circular)
                    .fill(ogcIndex == ogcPage ? Color.white : Color.white.opacity(0.28))
                    .frame(width: ogcIndex == ogcPage ? 18 : 7, height: 7)
                    .animation(.easeInOut(duration: 0.2), value: ogcPage)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("引导页第 \(ogcPage + 1) 页，共 3 页")
    }
}

private struct OGCCompassOnboardingHero: View {
    @State private var ogcAngle = 0.0

    var body: some View {
        GeometryReader { ogcGeometry in
            let ogcSize = min(ogcGeometry.size.width, ogcGeometry.size.height)
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    .frame(width: ogcSize * 0.98, height: ogcSize * 0.98)
                Circle()
                    .stroke(Color.white.opacity(0.28), lineWidth: 1)
                    .frame(width: ogcSize * 0.8, height: ogcSize * 0.8)
                Circle()
                    .fill(OGCTheme.ogcGreen.opacity(0.12))
                    .frame(width: ogcSize * 0.62, height: ogcSize * 0.62)
                ForEach(0..<24, id: \.self) { ogcIndex in
                    Capsule()
                        .fill(Color.white.opacity(ogcIndex % 6 == 0 ? 0.9 : 0.35))
                        .frame(width: ogcIndex % 6 == 0 ? 2.5 : 1.2, height: ogcIndex % 6 == 0 ? 16 : 9)
                        .offset(y: -ogcSize * 0.44)
                        .rotationEffect(.degrees(Double(ogcIndex) * 15))
                }
                Circle()
                    .fill(OGCTheme.ogcPanelDeep)
                    .frame(width: ogcSize * 0.46, height: ogcSize * 0.46)
                Text("北")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.red)
                OGCNeedleShape()
                    .fill(.red)
                    .frame(width: 18, height: ogcSize * 0.32)
                    .offset(y: -ogcSize * 0.16)
                    .rotationEffect(.degrees(ogcAngle))
                Circle()
                    .fill(.white)
                    .frame(width: 9, height: 9)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            withAnimation(.linear(duration: 9).repeatForever(autoreverses: false)) {
                ogcAngle = 360
            }
        }
    }
}

private struct OGCWatermarkOnboardingHero: View {
    var body: some View {
        GeometryReader { ogcGeometry in
            let ogcWidth = ogcGeometry.size.width
            let ogcHeight = ogcGeometry.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(OGCTheme.ogcPanelDeep)
                    .frame(width: min(ogcWidth, 300), height: ogcHeight * 0.9)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(red: 0.12, green: 0.16, blue: 0.2))
                    .frame(width: min(ogcWidth, 272), height: ogcHeight * 0.72)
                    .overlay(alignment: .bottom) {
                        ZStack {
                            OGCOboardingTriangle()
                                .fill(Color(red: 0.16, green: 0.24, blue: 0.28))
                                .frame(width: 210, height: 100)
                            OGCOboardingTriangle()
                                .fill(Color(red: 0.2, green: 0.31, blue: 0.34))
                                .frame(width: 130, height: 80)
                                .offset(x: 42)
                            Circle()
                                .fill(OGCTheme.ogcAccent.opacity(0.9))
                                .frame(width: 34, height: 34)
                                .offset(x: 62, y: -62)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                VStack(alignment: .leading, spacing: 3) {
                    Text("北纬 39.92°")
                    Text("东经 116.40°")
                    Text("北京市朝阳区")
                }
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.white)
                .padding(8)
                .background(OGCTheme.ogcPanel.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .frame(width: min(ogcWidth * 0.52, 160), height: 82, alignment: .topLeading)
                .offset(x: -min(ogcWidth, 300) * 0.18, y: ogcHeight * 0.28)
                Image(systemName: "camera.aperture")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(.white.opacity(0.9))
                    .offset(y: -ogcHeight * 0.36)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct OGCOboardingTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var ogcPath = Path()
        ogcPath.move(to: CGPoint(x: rect.midX, y: rect.minY))
        ogcPath.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        ogcPath.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        ogcPath.closeSubpath()
        return ogcPath
    }
}

struct OGCNeedleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var ogcPath = Path()
        ogcPath.move(to: CGPoint(x: rect.midX, y: rect.minY))
        ogcPath.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        ogcPath.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        ogcPath.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        ogcPath.closeSubpath()
        return ogcPath
    }
}
