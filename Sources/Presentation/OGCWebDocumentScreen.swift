// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI
import WebKit
import os

struct OGCWebDocumentScreen: View {
    @State private var ogcIsLoading = true
    @State private var ogcErrorMessage: String?
    @State private var ogcReloadToken = UUID()
    let ogcRequest: OGCDocumentRequest
    let ogcClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Button {
                    ogcClose()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(OGCCopy.ogcBack)
                .accessibilityIdentifier("document_back")

                Text(ogcRequest.ogcTitle)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Spacer()

                Button {
                    ogcErrorMessage = nil
                    ogcReloadToken = UUID()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(OGCCopy.ogcRefresh)
                .accessibilityIdentifier("document_refresh")
            }
            .padding(.horizontal, 6)
            .frame(height: 52)

            ZStack {
                let ogcErrorText = ogcErrorMessage
                OGCWebView(
                    ogcRequest: ogcRequest,
                    ogcReloadToken: ogcReloadToken,
                    ogcIsLoading: $ogcIsLoading,
                    ogcErrorMessage: $ogcErrorMessage
                )
                if ogcIsLoading {
                    ProgressView()
                        .tint(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.35))
                }
                if let ogcErrorText {
                    VStack(spacing: 10) {
                        Text(OGCCopy.ogcDocumentLoadFailed)
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Text(verbatim: ogcErrorText)
                            .font(.system(size: 11))
                            .foregroundStyle(OGCTheme.ogcMuted)
                            .lineLimit(2)
                        Button(OGCCopy.ogcRetry) {
                            ogcErrorMessage = nil
                            ogcReloadToken = UUID()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(18)
                    .background(Color.black.opacity(0.85), in: RoundedRectangle(cornerRadius: 6))
                    .padding(24)
                }
            }
        }
        .background(OGCTheme.ogcBackground.ignoresSafeArea())
    }
}

private struct OGCWebView: UIViewRepresentable {
    let ogcRequest: OGCDocumentRequest
    let ogcReloadToken: UUID
    @Binding var ogcIsLoading: Bool
    @Binding var ogcErrorMessage: String?

    func makeCoordinator() -> Coordinator {
        Coordinator(ogcIsLoading: $ogcIsLoading, ogcErrorMessage: $ogcErrorMessage)
    }

    func makeUIView(context: Context) -> WKWebView {
        let ogcConfiguration = WKWebViewConfiguration()
        let ogcWebView = WKWebView(frame: .zero, configuration: ogcConfiguration)
        ogcWebView.navigationDelegate = context.coordinator
        ogcWebView.isOpaque = false
        ogcWebView.backgroundColor = .black
        ogcWebView.scrollView.backgroundColor = .black
        context.coordinator.ogcLastToken = ogcReloadToken
        ogcLoad(ogcWebView)
        return ogcWebView
    }

    func updateUIView(_ ogcWebView: WKWebView, context: Context) {
        guard context.coordinator.ogcLastToken != ogcReloadToken else { return }
        context.coordinator.ogcLastToken = ogcReloadToken
        ogcLoad(ogcWebView)
    }

    private func ogcLoad(_ ogcWebView: WKWebView) {
        ogcIsLoading = true
        ogcErrorMessage = nil
        if ogcRequest.ogcIsLocal {
            ogcWebView.loadFileURL(
                ogcRequest.ogcURL,
                allowingReadAccessTo: ogcRequest.ogcURL.deletingLastPathComponent()
            )
        } else {
            ogcWebView.load(URLRequest(url: ogcRequest.ogcURL))
        }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var ogcIsLoading: Bool
        @Binding var ogcErrorMessage: String?
        var ogcLastToken: UUID?
        private let ogcLogger = Logger(subsystem: "com.tracking.altitude.lunar", category: "document")

        init(ogcIsLoading: Binding<Bool>, ogcErrorMessage: Binding<String?>) {
            _ogcIsLoading = ogcIsLoading
            _ogcErrorMessage = ogcErrorMessage
        }

        func webView(_ ogcWebView: WKWebView, didStartProvisionalNavigation ogcNavigation: WKNavigation?) {
            ogcIsLoading = true
        }

        func webView(_ ogcWebView: WKWebView, didFinish ogcNavigation: WKNavigation?) {
            ogcIsLoading = false
        }

        func webView(
            _ ogcWebView: WKWebView,
            didFailProvisionalNavigation ogcNavigation: WKNavigation?,
            withError ogcError: Error
        ) {
            ogcIsLoading = false
            ogcErrorMessage = ogcError.localizedDescription
            ogcLogger.error("文档加载失败: \(ogcError.localizedDescription, privacy: .public)")
        }

        func webView(
            _ ogcWebView: WKWebView,
            didFail ogcNavigation: WKNavigation?,
            withError ogcError: Error
        ) {
            ogcIsLoading = false
            ogcErrorMessage = ogcError.localizedDescription
            ogcLogger.error("文档加载失败: \(ogcError.localizedDescription, privacy: .public)")
        }
    }
}
