// Architecture: MVIStateMachine
// Layer: Presentation

import CoreLocation
import SwiftUI

enum OGCCompassRoute: Hashable {
    case ogcSettings
}

struct OGCCompassTabView: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @State private var ogcPath: [OGCCompassRoute] = []

    var body: some View {
        NavigationStack(path: $ogcPath) {
            OGCCompassScreen {
                ogcPath.append(.ogcSettings)
            }
            .navigationDestination(for: OGCCompassRoute.self) { ogcRoute in
                switch ogcRoute {
                case .ogcSettings:
                    OGCSettingsScreen {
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

struct OGCCompassScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @State private var ogcDidTrack = false
    let ogcOpenSettings: () -> Void

    private var ogcHeading: Double {
        let ogcRaw = ogcModel.ogcLocation.ogcHeading ?? 0
        let ogcNormalized = ogcRaw.truncatingRemainder(dividingBy: 360)
        return ogcNormalized < 0 ? ogcNormalized + 360 : ogcNormalized
    }

    private var ogcSectorIndex: Int {
        Int((ogcHeading + 22.5) / 45.0) % 8
    }

    private var ogcDirectionText: String {
        "\(OGCCopy.ogcCompassDirection(ogcSectorIndex)) \(Int(ogcHeading))°"
    }

    var body: some View {
        GeometryReader { ogcGeometry in
            ZStack {
                OGCTheme.ogcBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        Button {
                            ogcOpenSettings()
                        } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 22, weight: .regular))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("compass_settings")
                        .accessibilityLabel("设置")
                    }
                    .padding(.trailing, 8)
                    .padding(.top, 2)

                    Spacer(minLength: 4)

                    let ogcDialSize = max(80, min(ogcGeometry.size.width - 64, 310))
                    OGCCompassDial(ogcHeading: ogcHeading)
                        .frame(width: ogcDialSize, height: ogcDialSize)
                        .frame(maxWidth: .infinity)

                    Text(ogcDirectionText)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.top, 10)
                        .accessibilityIdentifier("compass_direction")

                    Spacer(minLength: 14)

                    OGCCompassReadouts()
                        .padding(.horizontal, 28)

                    Text(ogcModel.ogcLocation.ogcAddress)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.top, 18)
                        .padding(.horizontal, 24)
                        .accessibilityIdentifier("compass_address")

                    Spacer(minLength: 22)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            if !ogcModel.ogcShowUsageNotice {
                ogcModel.ogcLocation.ogcStart()
                ogcModel.ogcLocation.ogcStartHeadingUpdates()
            }
            if !ogcDidTrack {
                ogcDidTrack = true
                OGCAnalytics.ogcTrack("compass_show")
            }
        }
        .onChange(of: ogcModel.ogcShowUsageNotice) { ogcShowing in
            guard !ogcShowing else { return }
            ogcModel.ogcLocation.ogcStart()
            ogcModel.ogcLocation.ogcStartHeadingUpdates()
        }
        .onDisappear {
            ogcModel.ogcLocation.ogcStopHeadingUpdates()
        }
    }
}

private struct OGCCompassDial: View {
    let ogcHeading: Double

    private let ogcLabels = ["北", "30°", "60°", "东", "120°", "150°", "南", "210°", "240°", "西", "300°", "330°"]

    var body: some View {
        GeometryReader { ogcGeometry in
            let ogcSize = min(ogcGeometry.size.width, ogcGeometry.size.height)
            let ogcRadius = ogcSize / 2
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.7), lineWidth: 1.0)

                ForEach(0..<12, id: \.self) { ogcIndex in
                    Capsule()
                        .fill(Color.white)
                        .frame(width: 2.0, height: ogcIndex % 3 == 0 ? 14 : 9)
                        .offset(y: -ogcRadius + (ogcIndex % 3 == 0 ? 9 : 7))
                        .rotationEffect(.degrees(Double(ogcIndex) * 30))
                }

                ForEach(0..<12, id: \.self) { ogcIndex in
                    Text(ogcLabels[ogcIndex])
                        .font(.system(size: ogcIndex % 3 == 0 ? 13 : 10, weight: .bold))
                        .foregroundStyle(ogcIndex == 0 ? Color.red : Color.white)
                        .offset(y: -ogcRadius * 0.72)
                        .rotationEffect(.degrees(Double(ogcIndex) * 30))
                }

                ZStack {
                    OGCNeedleHalf(ogcPointsUp: true)
                        .fill(Color.red)
                        .frame(width: 16, height: ogcSize * 0.24)
                        .offset(y: -ogcSize * 0.12)
                    OGCNeedleHalf(ogcPointsUp: false)
                        .fill(Color.white.opacity(0.92))
                        .frame(width: 16, height: ogcSize * 0.24)
                        .offset(y: ogcSize * 0.12)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 9, height: 9)
                }
                .rotationEffect(.degrees(-ogcHeading))
                .animation(.easeOut(duration: 0.05), value: ogcHeading)
            }
            .frame(width: ogcSize, height: ogcSize)
            .position(x: ogcGeometry.size.width / 2, y: ogcGeometry.size.height / 2)
        }
    }
}

private struct OGCNeedleHalf: Shape {
    let ogcPointsUp: Bool

    func path(in rect: CGRect) -> Path {
        var ogcPath = Path()
        if ogcPointsUp {
            ogcPath.move(to: CGPoint(x: rect.midX, y: rect.minY))
            ogcPath.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            ogcPath.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        } else {
            ogcPath.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            ogcPath.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            ogcPath.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        }
        ogcPath.closeSubpath()
        return ogcPath
    }
}

private struct OGCCompassReadouts: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel

    private var ogcLongitudeText: String {
        guard let ogcCoordinate = ogcModel.ogcLocation.ogcCoordinate else { return "--" }
        return String(format: "%.2f°", ogcCoordinate.longitude)
    }

    private var ogcLatitudeText: String {
        guard let ogcCoordinate = ogcModel.ogcLocation.ogcCoordinate else { return "--" }
        return String(format: "%.2f°", ogcCoordinate.latitude)
    }

    private var ogcAltitudeText: String {
        guard let ogcAltitude = ogcModel.ogcLocation.ogcAltitude else { return "--" }
        return String(format: "%.1f米", ogcAltitude)
    }

    private var ogcPressureText: String {
        guard let ogcPressure = ogcModel.ogcLocation.ogcPressureHPa else { return "--" }
        return String(format: "%.2f hPa", ogcPressure)
    }

    var body: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 14) {
            GridRow {
                OGCReadoutCell(ogcTitle: OGCCopy.ogcCompassLongitude, ogcValue: ogcLongitudeText, ogcIdentifier: "compass_longitude")
                OGCReadoutCell(ogcTitle: OGCCopy.ogcCompassLatitude, ogcValue: ogcLatitudeText, ogcIdentifier: "compass_latitude")
            }
            GridRow {
                OGCReadoutCell(ogcTitle: OGCCopy.ogcCompassAltitude, ogcValue: ogcAltitudeText, ogcIdentifier: "compass_altitude")
                OGCReadoutCell(ogcTitle: OGCCopy.ogcCompassPressure, ogcValue: ogcPressureText, ogcIdentifier: "compass_pressure")
            }
        }
    }
}

private struct OGCReadoutCell: View {
    let ogcTitle: String
    let ogcValue: String
    let ogcIdentifier: String

    var body: some View {
        VStack(spacing: 5) {
            Text(ogcTitle)
                .font(.system(size: 15))
                .foregroundStyle(.white)
            Text(ogcValue)
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityIdentifier(ogcIdentifier)
        }
        .frame(maxWidth: .infinity)
    }
}
