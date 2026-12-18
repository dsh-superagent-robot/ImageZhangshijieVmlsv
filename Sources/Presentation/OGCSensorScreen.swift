// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

enum OGCSensorRoute: Hashable {
    case ogcHistory
}

struct OGCSensorTabView: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @State private var ogcPath: [OGCSensorRoute] = []

    var body: some View {
        NavigationStack(path: $ogcPath) {
            OGCSensorScreen {
                ogcPath.append(.ogcHistory)
            }
            .navigationDestination(for: OGCSensorRoute.self) { ogcRoute in
                switch ogcRoute {
                case .ogcHistory:
                    OGCIntentWorkspace {
                        ogcPath.removeAll()
                    }
                }
            }
        }
        .onChange(of: ogcPath.count) { ogcCount in
            ogcModel.ogcTabBarHidden = ogcCount > 0
        }
    }
}

struct OGCSensorScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @StateObject private var ogcRecorder = OGCRecorder()
    @State private var ogcDidTrack = false
    let ogcOpenHistory: () -> Void

    private var ogcPressureReadout: String {
        guard let ogcValue = ogcRecorder.ogcLatestPressure else {
            return OGCCopy.ogcSensorPressurePlaceholder
        }
        return String(format: "%.1f hPa", ogcValue)
    }

    private var ogcAltitudeReadout: String {
        guard let ogcValue = ogcRecorder.ogcLatestAltitude else {
            return OGCCopy.ogcSensorAltitudePlaceholder
        }
        return String(format: "%.2f m", ogcValue)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 6) {
                        Text(OGCCopy.ogcSensorTimer)
                            .font(.system(size: 13))
                            .foregroundStyle(OGCTheme.ogcMuted)
                        Text(ogcRecorder.ogcTimerText)
                            .font(.system(size: 30, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white)
                            .accessibilityIdentifier("sensor_timer")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)

                    OGCChartBlock(
                        ogcTitle: OGCCopy.ogcSensorPressureTitle,
                        ogcReadout: ogcPressureReadout,
                        ogcSamples: ogcRecorder.ogcPressureSamples,
                        ogcColor: .white,
                        ogcValueFormatter: { String(format: "%.1f hPa", $0) }
                    )

                    OGCChartBlock(
                        ogcTitle: OGCCopy.ogcSensorAltitudeTitle,
                        ogcReadout: ogcAltitudeReadout,
                        ogcSamples: ogcRecorder.ogcAltitudeSamples,
                        ogcColor: OGCTheme.ogcGreen,
                        ogcValueFormatter: { String(format: "%.2f m", $0) }
                    )
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)

            VStack(spacing: 8) {
                if let ogcSaveError = ogcRecorder.ogcSaveError {
                    Text(ogcSaveError)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                Button {
                    ogcToggleRecording()
                } label: {
                    Text(ogcRecorder.ogcIsRecording ? OGCCopy.ogcSensorStop : OGCCopy.ogcSensorStart)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(ogcRecorder.ogcIsRecording ? Color.red : Color(uiColor: .systemBlue))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 20)
                .accessibilityIdentifier("sensor_record")

                Button {
                    ogcOpenHistory()
                } label: {
                    Text(OGCCopy.ogcSensorHistory)
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sensor_history")
            }
            .padding(.bottom, 4)
        }
        .background(OGCTheme.ogcBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .alert(OGCCopy.ogcSensorUnsupportedTitle, isPresented: $ogcRecorder.ogcShowUnsupportedAlert) {
            Button(OGCCopy.ogcSensorConfirm, role: .cancel) {}
        } message: {
            Text(OGCCopy.ogcSensorUnsupportedMessage)
        }
        .onAppear {
            if !ogcDidTrack {
                ogcDidTrack = true
                OGCAnalytics.ogcTrack("sensor_show")
            }
        }
        .onDisappear {
            if let ogcRecord = ogcRecorder.ogcStopSamplingOnDisappear() {
                Task { await ogcPersist(ogcRecord) }
            }
        }
        .onChange(of: ogcModel.ogcResumeEvent) { ogcEvent in
            guard let ogcEvent, ogcEvent.ogcAction == .ogcStartRecording else { return }
            guard ogcModel.ogcSubscription.ogcHasEntitlement else {
                ogcModel.ogcConsumeResumeEvent(ogcEvent)
                return
            }
            ogcModel.ogcConsumeResumeEvent(ogcEvent)
            ogcBeginRecording()
        }
    }

    private func ogcToggleRecording() {
        if ogcRecorder.ogcIsRecording {
            if let ogcRecord = ogcRecorder.ogcStopRecording() {
                Task { await ogcPersist(ogcRecord) }
            }
            return
        }
        guard ogcModel.ogcRequestAccess(.ogcStartRecording) else { return }
        ogcBeginRecording()
    }

    private func ogcBeginRecording() {
        guard !ogcRecorder.ogcIsRecording else { return }
        _ = ogcRecorder.ogcStartRecording()
    }

    private func ogcPersist(_ ogcRecord: OGCRecord) async {
        do {
            _ = try await ogcModel.ogcFeature.ogcChange(.ogcSave(ogcRecord))
        } catch {
            ogcRecorder.ogcSaveError = "\(OGCCopy.ogcSensorErrorSave)\(error.localizedDescription)"
        }
    }
}

private struct OGCChartBlock: View {
    let ogcTitle: String
    let ogcReadout: String
    let ogcSamples: [OGCSensorSample]
    let ogcColor: Color
    let ogcValueFormatter: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(ogcTitle)
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                Spacer()
                Text(ogcReadout)
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ogcSamples.isEmpty ? OGCTheme.ogcMuted : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            OGCChart(
                ogcSamples: ogcSamples,
                ogcColor: ogcColor,
                ogcValueFormatter: ogcValueFormatter
            )
            .frame(height: 128)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(OGCTheme.ogcPanel)
        )
    }
}

private struct OGCChart: View {
    let ogcSamples: [OGCSensorSample]
    let ogcColor: Color
    let ogcValueFormatter: (Double) -> String

    private var ogcValues: [Double] { ogcSamples.map(\.ogcValue) }

    private var ogcValueRange: ClosedRange<Double> {
        guard let ogcMin = ogcValues.min(), let ogcMax = ogcValues.max() else { return 0...1 }
        if ogcMin == ogcMax {
            return (ogcMin - 1)...(ogcMax + 1)
        }
        let ogcPadding = (ogcMax - ogcMin) * 0.12
        return (ogcMin - ogcPadding)...(ogcMax + ogcPadding)
    }

    private var ogcMaxTime: Double {
        max(ogcSamples.last?.ogcTime ?? 0, 1)
    }

    var body: some View {
        GeometryReader { ogcGeometry in
            let ogcLabelWidth: CGFloat = 56
            let ogcPlotWidth = max(ogcGeometry.size.width - ogcLabelWidth, 1)
            let ogcPlotHeight = max(ogcGeometry.size.height - 18, 1)
            ZStack(alignment: .topLeading) {
                VStack(alignment: .trailing, spacing: 0) {
                    Text(ogcValueFormatter(ogcValueRange.upperBound))
                    Spacer()
                    Text(ogcValueFormatter(ogcValueRange.lowerBound))
                }
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(OGCTheme.ogcMuted)
                .frame(width: ogcLabelWidth - 6, height: ogcPlotHeight, alignment: .trailing)

                Canvas { ogcContext, _ in
                    var ogcGrid = Path()
                    for ogcStep in 0...4 {
                        let ogcY = ogcPlotHeight * CGFloat(ogcStep) / 4
                        ogcGrid.move(to: CGPoint(x: ogcLabelWidth, y: ogcY))
                        ogcGrid.addLine(to: CGPoint(x: ogcLabelWidth + ogcPlotWidth, y: ogcY))
                    }
                    for ogcStep in 0...3 {
                        let ogcX = ogcLabelWidth + ogcPlotWidth * CGFloat(ogcStep) / 3
                        ogcGrid.move(to: CGPoint(x: ogcX, y: 0))
                        ogcGrid.addLine(to: CGPoint(x: ogcX, y: ogcPlotHeight))
                    }
                    ogcContext.stroke(ogcGrid, with: .color(Color.white.opacity(0.1)), lineWidth: 0.5)

                    guard ogcSamples.count > 1 else { return }
                    var ogcLine = Path()
                    for (ogcIndex, ogcSample) in ogcSamples.enumerated() {
                        let ogcX = ogcLabelWidth + ogcPlotWidth * CGFloat(ogcSample.ogcTime / ogcMaxTime)
                        let ogcNormalized = (ogcSample.ogcValue - ogcValueRange.lowerBound)
                            / (ogcValueRange.upperBound - ogcValueRange.lowerBound)
                        let ogcY = ogcPlotHeight * (1 - CGFloat(ogcNormalized))
                        if ogcIndex == 0 {
                            ogcLine.move(to: CGPoint(x: ogcX, y: ogcY))
                        } else {
                            ogcLine.addLine(to: CGPoint(x: ogcX, y: ogcY))
                        }
                    }
                    ogcContext.stroke(ogcLine, with: .color(ogcColor), lineWidth: 1.6)
                }
                .padding(.leading, ogcLabelWidth)
                .frame(width: ogcGeometry.size.width, height: ogcPlotHeight)

                HStack {
                    Text("00:00")
                    Spacer()
                    Text(Self.ogcTimeLabel(ogcMaxTime))
                }
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(OGCTheme.ogcMuted)
                .padding(.leading, ogcLabelWidth)
                .offset(y: ogcPlotHeight + 4)

                if ogcSamples.isEmpty {
                    Text("等待数据")
                        .font(.system(size: 12))
                        .foregroundStyle(OGCTheme.ogcMuted)
                        .frame(width: ogcPlotWidth, height: ogcPlotHeight, alignment: .center)
                        .padding(.leading, ogcLabelWidth)
                }
            }
        }
    }

    private static func ogcTimeLabel(_ ogcSeconds: Double) -> String {
        let ogcTotal = Int(max(0, ogcSeconds))
        return String(format: "%02d:%02d", ogcTotal / 60, ogcTotal % 60)
    }
}
