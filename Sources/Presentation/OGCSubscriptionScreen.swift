// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCSubscriptionScreen: View {
    let ogcContext: OGCSubscriptionContext

    var body: some View {
        OGCSubscriptionContent(ogcContext: ogcContext)
    }
}

struct OGCSubscriptionContent: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @EnvironmentObject private var ogcSubscription: OGCSubscriptionStore
    @Environment(\.dynamicTypeSize) private var ogcTypeSize
    @State private var ogcSelectedPlanID: String?
    @State private var ogcDocument: OGCDocumentRequest?

    let ogcContext: OGCSubscriptionContext

    private var ogcSelectedPlan: OGCSubscriptionPlan? {
        let ogcPlans = ogcSubscription.ogcPlans
        return ogcPlans.first { $0.id == ogcSelectedPlanID } ?? ogcPlans.first
    }

    var body: some View {
        GeometryReader { ogcGeometry in
            let ogcCompact = ogcGeometry.size.height < 720
            ZStack(alignment: .topTrailing) {
                OGCTheme.ogcBackground.ignoresSafeArea()

                Group {
                    if ogcTypeSize.isAccessibilitySize {
                        ScrollView {
                            ogcContent(ogcGeometry: ogcGeometry, ogcCompact: ogcCompact)
                        }
                    } else {
                        ogcContent(ogcGeometry: ogcGeometry, ogcCompact: ogcCompact)
                    }
                }

                Button {
                    ogcClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.black.opacity(0.38), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .padding(.top, 6)
                .padding(.trailing, 14)
                .accessibilityLabel("关闭")
                .accessibilityIdentifier("subscription_close")
            }
        }
        .fullScreenCover(item: $ogcDocument) { ogcRequest in
            OGCWebDocumentScreen(ogcRequest: ogcRequest) {
                ogcDocument = nil
            }
        }
        .onAppear {
            if ogcSelectedPlanID == nil {
                ogcSelectedPlanID = ogcSubscription.ogcPlans.first?.id
            }
        }
    }

    @ViewBuilder
    private func ogcContent(ogcGeometry: GeometryProxy, ogcCompact: Bool) -> some View {
        VStack(spacing: ogcCompact ? 6 : 10) {
            OGCSubscriptionHero(ogcCompact: ogcCompact)
                .frame(height: ogcCompact ? min(max(ogcGeometry.size.height * 0.15, 78), 108) : min(ogcGeometry.size.height * 0.2, 168))

            VStack(spacing: 3) {
                Text(OGCCopy.ogcUnlockTitle)
                    .font(.system(size: ogcCompact ? 22 : 26, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Text(OGCCopy.ogcUnlockSubtitle)
                    .font(.system(size: ogcCompact ? 12 : 13))
                    .foregroundStyle(OGCTheme.ogcMuted)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }

            VStack(alignment: .leading, spacing: ogcCompact ? 5 : 7) {
                Text(OGCCopy.ogcPlanBenefits)
                    .font(.system(size: ogcCompact ? 13 : 14, weight: .semibold))
                    .foregroundStyle(.white)
                OGCBenefitRow(ogcIcon: "map.fill", ogcText: OGCCopy.ogcBenefitWeather, ogcCompact: ogcCompact)
                OGCBenefitRow(ogcIcon: "chart.xyaxis.line", ogcText: OGCCopy.ogcBenefitSensor, ogcCompact: ogcCompact)
                OGCBenefitRow(ogcIcon: "camera.fill", ogcText: OGCCopy.ogcBenefitWatermark, ogcCompact: ogcCompact)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: ogcCompact ? 6 : 8) {
                ForEach(ogcSubscription.ogcPlans) { ogcPlan in
                    OGCPlanRow(
                        ogcPlan: ogcPlan,
                        ogcPrice: ogcSubscription.ogcDisplayPrice(ogcPlan: ogcPlan),
                        ogcIsSelected: ogcPlan.id == ogcSelectedPlan?.id,
                        ogcCompact: ogcCompact
                    ) {
                        ogcSelectedPlanID = ogcPlan.id
                    }
                }
            }

            Spacer(minLength: 0)

            if let ogcNotice = ogcSubscription.ogcNotice {
                Text(ogcNotice)
                    .font(.system(size: 11))
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }

            Text(ogcTrialNote(ogcCompact: ogcCompact))
                .font(.system(size: ogcCompact ? 10.5 : 11.5))
                .foregroundStyle(OGCTheme.ogcMuted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .accessibilityIdentifier("subscription_trial")

            Button {
                ogcSubscribe()
            } label: {
                ZStack {
                    Text(OGCCopy.ogcPlanSubscribe)
                        .font(.system(size: ogcCompact ? 16 : 18, weight: .bold))
                        .foregroundStyle(.black)
                    if ogcSubscription.ogcBusy {
                        ProgressView()
                            .tint(.black)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: ogcCompact ? 46 : 50)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(ogcSubscription.ogcBusy)
            .accessibilityIdentifier("subscription_subscribe")

            HStack(spacing: 8) {
                Button(OGCCopy.ogcPaywallRestore) {
                    ogcRestore()
                }
                .disabled(ogcSubscription.ogcBusy)
                .accessibilityIdentifier("subscription_restore")
                Button(OGCCopy.ogcPaywallTerms) {
                    ogcDocument = ogcModel.ogcTermsDocument
                }
                .accessibilityIdentifier("subscription_terms")
                Button(OGCCopy.ogcPaywallPrivacy) {
                    ogcDocument = ogcModel.ogcPrivacyDocument
                }
                .accessibilityIdentifier("subscription_privacy")
            }
            .font(.system(size: ogcCompact ? 11 : 12, weight: .medium))
            .foregroundStyle(.white)
            .buttonStyle(.plain)

            Text(OGCCopy.ogcPaywallDisclaimer)
                .font(.system(size: ogcCompact ? 8.5 : 9.5))
                .foregroundStyle(OGCTheme.ogcMuted)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .padding(.bottom, 2)
                .accessibilityIdentifier("subscription_disclaimer")
        }
        .padding(.horizontal, 20)
        .padding(.top, ogcCompact ? 44 : 46)
        .padding(.bottom, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func ogcTrialNote(ogcCompact: Bool) -> String {
        guard let ogcPlan = ogcSelectedPlan else { return "" }
        let ogcPrice = ogcSubscription.ogcDisplayPrice(ogcPlan: ogcPlan)
        if ogcPlan.ogcTrialDays > 0 {
            return OGCCopy.ogcPlanTrialFree(ogcPlan.ogcTrialDays, ogcPrice)
        }
        return "\(ogcPlan.ogcTitle)自动续订，可随时取消"
    }

    private func ogcSubscribe() {
        guard let ogcPlan = ogcSelectedPlan, !ogcSubscription.ogcBusy else { return }
        Task {
            let ogcSucceeded = await ogcSubscription.ogcPurchase(ogcProductID: ogcPlan.id)
            if ogcSucceeded {
                ogcModel.ogcHandleSubscriptionSuccess(ogcContext: ogcContext)
            }
        }
    }

    private func ogcRestore() {
        guard !ogcSubscription.ogcBusy else { return }
        Task {
            let ogcSucceeded = await ogcSubscription.ogcRestore()
            if ogcSucceeded {
                ogcModel.ogcHandleSubscriptionSuccess(ogcContext: ogcContext)
            }
        }
    }

    private func ogcClose() {
        switch ogcContext {
        case .ogcOnboarding:
            ogcModel.ogcFinishOnboarding()
        case .ogcMemberCenter, .ogcStartup:
            ogcModel.ogcClosePaywall()
        }
    }
}

private struct OGCBenefitRow: View {
    let ogcIcon: String
    let ogcText: String
    let ogcCompact: Bool

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: ogcIcon)
                .font(.system(size: ogcCompact ? 12 : 13, weight: .semibold))
                .foregroundStyle(OGCTheme.ogcAccent)
                .frame(width: 17)
            Text(ogcText)
                .font(.system(size: ogcCompact ? 12 : 13))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }
}

private struct OGCPlanRow: View {
    let ogcPlan: OGCSubscriptionPlan
    let ogcPrice: String
    let ogcIsSelected: Bool
    let ogcCompact: Bool
    let ogcSelect: () -> Void

    var body: some View {
        Button(action: ogcSelect) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Text(ogcPlan.ogcTitle)
                            .font(.system(size: ogcCompact ? 15 : 18, weight: .semibold))
                            .foregroundStyle(.white)
                        if ogcPlan.ogcTrialDays > 0 {
                            Text(OGCCopy.ogcPlanOffer)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(OGCTheme.ogcAccent)
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                        }
                    }
                    Text("\(ogcPrice)\(ogcPlan.ogcSuffix)")
                        .font(.system(size: ogcCompact ? 14 : 18, weight: .medium))
                        .foregroundStyle(OGCTheme.ogcMuted)
                }
                Spacer(minLength: 0)
                Image(systemName: ogcIsSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 19))
                    .foregroundStyle(ogcIsSelected ? OGCTheme.ogcAccent : OGCTheme.ogcMuted)
            }
            .padding(.horizontal, 14)
            .frame(height: ogcCompact ? 56 : 82)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(OGCTheme.ogcPanel)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(ogcIsSelected ? OGCTheme.ogcAccent : Color.clear, lineWidth: 1.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("plan_\(ogcPlan.id)")
    }
}

private struct OGCSubscriptionHero: View {
    let ogcCompact: Bool

    var body: some View {
        GeometryReader { ogcGeometry in
            let ogcSize = min(ogcGeometry.size.width, ogcGeometry.size.height)
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    .frame(width: ogcSize * 0.99, height: ogcSize * 0.99)
                Circle()
                    .stroke(OGCTheme.ogcAccent.opacity(0.45), lineWidth: 1.4)
                    .frame(width: ogcSize * 0.82, height: ogcSize * 0.82)
                Circle()
                    .fill(OGCTheme.ogcPanelDeep)
                    .frame(width: ogcSize * 0.58, height: ogcSize * 0.58)
                ForEach(0..<24, id: \.self) { ogcIndex in
                    Capsule()
                        .fill(Color.white.opacity(ogcIndex % 6 == 0 ? 0.85 : 0.3))
                        .frame(width: ogcIndex % 6 == 0 ? 2.4 : 1.1, height: ogcIndex % 6 == 0 ? 12 : 7)
                        .offset(y: -ogcSize * 0.445)
                        .rotationEffect(.degrees(Double(ogcIndex) * 15))
                }
                OGCNeedleShape()
                    .fill(.red)
                    .frame(width: 13, height: ogcSize * 0.28)
                    .offset(y: -ogcSize * 0.14)
                OGCNeedleShape()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: 13, height: ogcSize * 0.28)
                    .rotationEffect(.degrees(180))
                    .offset(y: ogcSize * 0.14)
                Circle()
                    .fill(.white)
                    .frame(width: 7, height: 7)

                HStack(spacing: 5) {
                    Image(systemName: "camera.aperture")
                    Text("8 种水印")
                }
                .font(.system(size: ogcCompact ? 9 : 10, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(OGCTheme.ogcAccent, in: Capsule())
                .offset(x: ogcSize * 0.29, y: -ogcSize * 0.28)

                HStack(spacing: 5) {
                    Image(systemName: "location.north.line.fill")
                    Text("实时方位")
                }
                .font(.system(size: ogcCompact ? 9 : 10, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(OGCTheme.ogcPanel, in: Capsule())
                .offset(x: -ogcSize * 0.3, y: ogcSize * 0.25)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
