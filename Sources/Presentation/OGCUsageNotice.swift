// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCUsageNotice: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @State private var ogcDocument: OGCDocumentRequest?

    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text(OGCCopy.ogcUsageTitle)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)

                Text(ogcBody)
                    .font(.system(size: 17))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(4)
                    .environment(\.openURL, OpenURLAction { ogcURL in
                        if ogcURL.scheme == "ogc", ogcURL.host == "terms" {
                            ogcDocument = ogcModel.ogcTermsDocument
                            return .handled
                        }
                        if ogcURL.scheme == "ogc", ogcURL.host == "privacy" {
                            ogcDocument = ogcModel.ogcPrivacyDocument
                            return .handled
                        }
                        return .systemAction
                    })

                VStack(spacing: 8) {
                    Button {
                        ogcModel.ogcAcceptUsage()
                    } label: {
                        Text(OGCCopy.ogcUsageAccept)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(OGCTheme.ogcGreen)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("usage_accept")

                    Button {
                        ogcModel.ogcRejectUsage()
                    } label: {
                        Text(OGCCopy.ogcUsageReject)
                            .font(.system(size: 15))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(Color.black.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(22)
            .frame(maxWidth: 340)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 20)
        }
        .fullScreenCover(item: $ogcDocument) { ogcRequest in
            OGCWebDocumentScreen(ogcRequest: ogcRequest) {
                ogcDocument = nil
            }
        }
    }

    private var ogcBody: AttributedString {
        var ogcText = AttributedString("在您使用前,您可以详细浏览:")
        var ogcTerms = AttributedString(OGCCopy.ogcUsageAgreement)
        ogcTerms.link = URL(string: "ogc://terms")
        ogcTerms.foregroundColor = .blue
        let ogcMiddle = AttributedString("及")
        var ogcPrivacy = AttributedString(OGCCopy.ogcUsagePrivacy)
        ogcPrivacy.link = URL(string: "ogc://privacy")
        ogcPrivacy.foregroundColor = .blue
        let ogcSuffix = AttributedString("的全部条款。如您同意并接受全部条款，可以点击下方'同意'开始使用我们的产品及服务。")
        ogcText.append(ogcTerms)
        ogcText.append(ogcMiddle)
        ogcText.append(ogcPrivacy)
        ogcText.append(ogcSuffix)
        return ogcText
    }
}

struct OGCRatingPanel: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 14) {
                Image(systemName: "star.circle.fill")
                    .font(.system(size: 44, weight: .regular))
                    .foregroundStyle(OGCTheme.ogcAccent)
                Text(OGCCopy.ogcRatingTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                HStack(spacing: 10) {
                    Button {
                        ogcModel.ogcRateApp()
                    } label: {
                        Text(OGCCopy.ogcRatingRate)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(Color.white)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rating_rate")

                    Button {
                        ogcModel.ogcDismissRating()
                    } label: {
                        Text(OGCCopy.ogcRatingLater)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(OGCTheme.ogcPanel)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rating_later")
                }
            }
            .padding(20)
            .frame(maxWidth: 300)
            .background(OGCTheme.ogcRatingPanel)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .padding(.horizontal, 28)
        }
    }
}
