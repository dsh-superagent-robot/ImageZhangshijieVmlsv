// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCSettingsScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @State private var ogcDocument: OGCDocumentRequest?
    let ogcGoBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            OGCNavigationHeader(ogcTitle: OGCCopy.ogcSettingsRow1, ogcBack: ogcGoBack)
            VStack(spacing: 12) {
                OGCSettingsRow(
                    ogcIcon: "crown.fill",
                    ogcTitle: OGCCopy.ogcSettingsRow1
                ) {
                    ogcModel.ogcPresentMemberCenter()
                }
                .accessibilityIdentifier("settings_membership")

                OGCSettingsRow(
                    ogcIcon: "doc.text.fill",
                    ogcTitle: OGCCopy.ogcSettingsRow2
                ) {
                    ogcDocument = ogcModel.ogcUserAgreementDocument
                }
                .accessibilityIdentifier("settings_terms")

                OGCSettingsRow(
                    ogcIcon: "hand.raised.fill",
                    ogcTitle: OGCCopy.ogcSettingsRow3
                ) {
                    ogcDocument = ogcModel.ogcPrivacyDocument
                }
                .accessibilityIdentifier("settings_privacy")
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            Spacer()
        }
        .background(OGCTheme.ogcBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .fullScreenCover(item: $ogcDocument) { ogcRequest in
            OGCWebDocumentScreen(ogcRequest: ogcRequest) {
                ogcDocument = nil
            }
        }
    }
}

private struct OGCSettingsRow: View {
    let ogcIcon: String
    let ogcTitle: String
    let ogcAction: () -> Void

    var body: some View {
        Button(action: ogcAction) {
            HStack(spacing: 14) {
                Image(systemName: ogcIcon)
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(.white)
                    .frame(width: 26)
                Text(ogcTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(OGCTheme.ogcMuted)
            }
            .padding(.horizontal, 16)
            .frame(height: 56)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(OGCTheme.ogcPanelDeep)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
