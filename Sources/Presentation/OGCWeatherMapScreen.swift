// Architecture: MVIStateMachine
// Layer: Presentation

import MapKit
import SwiftUI

struct OGCWeatherMapScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @StateObject private var ogcMapModel = OGCWeatherMapModel()
    @State private var ogcShowAlerts = false
    @State private var ogcDidTrack = false
    @State private var ogcRecenterToken = UUID()

    var body: some View {
        ZStack(alignment: .topLeading) {
            OGCWeatherMapView(
                ogcCoordinate: ogcModel.ogcLocation.ogcCoordinate,
                ogcPoints: ogcMapModel.ogcPoints,
                ogcFocusToken: ogcMapModel.ogcFocusToken,
                ogcRecenterToken: ogcRecenterToken
            )
            .ignoresSafeArea()

            OGCWeatherLayerPanel(
                ogcSelectedLayer: ogcMapModel.ogcSelectedLayer,
                ogcPointsCount: ogcMapModel.ogcPoints.count,
                ogcIsLoading: ogcMapModel.ogcIsLoadingPoints,
                ogcError: ogcMapModel.ogcLayerError,
                ogcLiveTap: ogcHandleLiveMode,
                ogcAlertsTap: ogcOpenAlerts,
                ogcLayerTap: ogcSelectLayer
            )
            .padding(.leading, 12)
            .padding(.top, 8)

            VStack {
                Spacer()
                HStack(alignment: .bottom) {
                    Button {
                        ogcRecenter()
                    } label: {
                        Image(systemName: "location.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.black.opacity(0.55), in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(OGCCopy.ogcBackToLocation)

                    Spacer()

                    Text(ogcModel.ogcLocation.ogcAddress)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .frame(maxWidth: 220, alignment: .trailing)
                        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 4))
                        .accessibilityIdentifier("weather_address")
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            ogcModel.ogcLocation.ogcStart()
            ogcModel.ogcLocation.ogcRequestLocationIfNeeded()
            if !ogcDidTrack {
                ogcDidTrack = true
                OGCAnalytics.ogcTrack("weather_show")
            }
            if ogcMapModel.ogcPoints.isEmpty {
                Task { await ogcMapModel.ogcLoadLayer(ogcService: ogcModel.ogcWeather) }
            }
        }
        .sheet(isPresented: $ogcShowAlerts) {
            OGCWeatherAlertsSheet(
                ogcAlerts: ogcMapModel.ogcAlerts,
                ogcIsLoading: ogcMapModel.ogcIsLoadingAlerts,
                ogcError: ogcMapModel.ogcAlertError,
                ogcReload: {
                    Task { await ogcMapModel.ogcLoadAlerts(ogcService: ogcModel.ogcWeather) }
                },
                ogcClose: { ogcShowAlerts = false }
            )
        }
        .onChange(of: ogcModel.ogcResumeEvent) { ogcEvent in
            guard let ogcEvent else { return }
            guard ogcModel.ogcSubscription.ogcHasEntitlement else {
                ogcModel.ogcConsumeResumeEvent(ogcEvent)
                return
            }
            switch ogcEvent.ogcAction {
            case .ogcWeatherLayer(let ogcLayer):
                ogcModel.ogcConsumeResumeEvent(ogcEvent)
                ogcMapModel.ogcSelectLayer(ogcLayer, ogcService: ogcModel.ogcWeather)
            case .ogcWeatherAlerts:
                ogcModel.ogcConsumeResumeEvent(ogcEvent)
                ogcShowAlerts = true
                Task { await ogcMapModel.ogcLoadAlerts(ogcService: ogcModel.ogcWeather) }
            default:
                break
            }
        }
    }

    private func ogcHandleLiveMode() {
        guard ogcModel.ogcRequestAccess(.ogcWeatherLayer(ogcMapModel.ogcSelectedLayer)) else { return }
        ogcMapModel.ogcRecenterFocus()
        Task { await ogcMapModel.ogcLoadLayer(ogcService: ogcModel.ogcWeather) }
    }

    private func ogcSelectLayer(_ ogcLayer: OGCWeatherLayer) {
        guard ogcModel.ogcRequestAccess(.ogcWeatherLayer(ogcLayer)) else { return }
        ogcMapModel.ogcSelectLayer(ogcLayer, ogcService: ogcModel.ogcWeather)
    }

    private func ogcOpenAlerts() {
        guard ogcModel.ogcRequestAccess(.ogcWeatherAlerts) else { return }
        ogcShowAlerts = true
        Task { await ogcMapModel.ogcLoadAlerts(ogcService: ogcModel.ogcWeather) }
    }

    private func ogcRecenter() {
        guard ogcModel.ogcLocation.ogcCoordinate != nil else { return }
        ogcRecenterToken = UUID()
    }
}

private struct OGCWeatherLayerPanel: View {
    let ogcSelectedLayer: OGCWeatherLayer
    let ogcPointsCount: Int
    let ogcIsLoading: Bool
    let ogcError: String?
    let ogcLiveTap: () -> Void
    let ogcAlertsTap: () -> Void
    let ogcLayerTap: (OGCWeatherLayer) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Button(action: ogcLiveTap) {
                Text(OGCCopy.ogcWeatherModeLive)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("weather_mode_live")

            Button(action: ogcAlertsTap) {
                Text(OGCCopy.ogcWeatherModeAlert)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(OGCTheme.ogcMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("weather_mode_alert")

            Rectangle()
                .fill(Color.white.opacity(0.25))
                .frame(width: 57, height: 1)

            ForEach(OGCWeatherLayer.ogcDisplayed) { ogcLayer in
                Button {
                    ogcLayerTap(ogcLayer)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: ogcLayer.ogcSymbol)
                            .font(.system(size: 12))
                            .frame(width: 15)
                        Text(ogcLayer.ogcTitle)
                            .font(.system(size: 11))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(ogcLayer == ogcSelectedLayer ? .white : OGCTheme.ogcMuted)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("weather_layer_\(ogcLayer.rawValue)")
            }

            if ogcIsLoading {
                ProgressView()
                    .controlSize(.mini)
                    .tint(.white)
            } else if ogcPointsCount == 0 {
                Text(OGCCopy.ogcNoLayerData)
                    .font(.system(size: 10))
                    .foregroundStyle(OGCTheme.ogcMuted)
                    .lineLimit(2)
            }
        }
        .padding(10)
        .frame(width: 136, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.black.opacity(0.55))
        )
    }
}

struct OGCWeatherAlertsSheet: View {
    let ogcAlerts: [OGCWeatherAlert]
    let ogcIsLoading: Bool
    let ogcError: String?
    let ogcReload: () -> Void
    let ogcClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(OGCCopy.ogcWeatherAlertTitle)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Button(action: ogcClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭")
                .accessibilityIdentifier("weather_alerts_close")
            }
            .padding(.horizontal, 16)
            .frame(height: 52)

            Group {
                if ogcIsLoading && ogcAlerts.isEmpty {
                    ProgressView(OGCCopy.ogcLoading)
                        .tint(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let ogcError, ogcAlerts.isEmpty {
                    VStack(spacing: 14) {
                        Text("天气预警加载失败：\(ogcError)")
                            .font(.system(size: 14))
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                        Button(OGCCopy.ogcRetry, action: ogcReload)
                            .buttonStyle(.borderedProminent)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if ogcAlerts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "cloud.sun.bolt")
                            .font(.system(size: 42, weight: .light))
                            .foregroundStyle(OGCTheme.ogcMuted)
                        Text(OGCCopy.ogcNoAlerts)
                            .font(.system(size: 15))
                            .foregroundStyle(OGCTheme.ogcMuted)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(ogcAlerts) { ogcAlert in
                                VStack(alignment: .leading, spacing: 7) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .font(.system(size: 14))
                                            .foregroundStyle(.orange)
                                        Text(ogcAlert.ogcTitle)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(.white)
                                        Spacer(minLength: 0)
                                    }
                                    HStack(spacing: 8) {
                                        if !ogcAlert.ogcType.isEmpty {
                                            Text(ogcAlert.ogcType)
                                                .font(.system(size: 12))
                                                .foregroundStyle(OGCTheme.ogcAccent)
                                        }
                                        if !ogcAlert.ogcLevel.isEmpty {
                                            Text(ogcAlert.ogcLevel)
                                                .font(.system(size: 12))
                                                .foregroundStyle(.orange)
                                        }
                                    }
                                    if !ogcAlert.ogcSummary.isEmpty {
                                        Text(ogcAlert.ogcSummary)
                                            .font(.system(size: 13))
                                            .foregroundStyle(OGCTheme.ogcMuted)
                                            .lineLimit(4)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(OGCTheme.ogcPanel)
                                )
                            }
                        }
                        .padding(16)
                    }
                }
            }
        }
        .background(OGCTheme.ogcBackground.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}
