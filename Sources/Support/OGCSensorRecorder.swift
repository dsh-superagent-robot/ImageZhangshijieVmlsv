// Architecture: MVIStateMachine
// Layer: Data

import CoreMotion
import Foundation
import os

struct OGCSensorSample: Identifiable, Equatable, Sendable {
    let id = UUID()
    var ogcTime: TimeInterval
    var ogcValue: Double
}

/// 气压/海拔记录页的采样与计时状态机。CMAltimeter 回调投递到主队列，
/// 只把提取出的 Double 结果交回 MainActor。
@MainActor
final class OGCRecorder: NSObject, ObservableObject {
    @Published private(set) var ogcIsRecording = false
    @Published private(set) var ogcElapsed: TimeInterval = 0
    @Published private(set) var ogcPressureSamples: [OGCSensorSample] = []
    @Published private(set) var ogcAltitudeSamples: [OGCSensorSample] = []
    @Published private(set) var ogcLatestPressure: Double?
    @Published private(set) var ogcLatestAltitude: Double?
    @Published var ogcShowUnsupportedAlert = false
    @Published var ogcSaveError: String?

    private let ogcAltimeter = CMAltimeter()
    private var ogcTimer: Timer?
    private var ogcStartDate: Date?
    private let ogcLogger = Logger(subsystem: "com.tracking.altitude.lunar", category: "sensor")

    var ogcTimerText: String {
        OGCDurationFormatter.ogcFormat(ogcElapsed)
    }

    func ogcStartRecording() -> Bool {
        guard !ogcIsRecording else { return false }
        guard CMAltimeter.isRelativeAltitudeAvailable() else {
            ogcShowUnsupportedAlert = true
            return false
        }
        ogcIsRecording = true
        ogcSaveError = nil
        ogcElapsed = 0
        ogcStartDate = Date()
        ogcPressureSamples.removeAll(keepingCapacity: true)
        ogcAltitudeSamples.removeAll(keepingCapacity: true)
        ogcLatestPressure = nil
        ogcLatestAltitude = nil
        ogcStartTimer()
        ogcStartAltitudeUpdates()
        return true
    }

    func ogcStopRecording() -> OGCRecord? {
        guard ogcIsRecording else { return nil }
        let ogcDuration = Date().timeIntervalSince(ogcStartDate ?? Date())
        ogcElapsed = max(0, ogcDuration)
        ogcIsRecording = false
        ogcStopTimer()
        ogcAltimeter.stopRelativeAltitudeUpdates()
        let ogcRecord = OGCRecord(
            ogcStartTime: ogcStartDate ?? Date(),
            ogcDuration: ogcElapsed,
            ogcPressureData: ogcPressureSamples.map(\.ogcValue),
            ogcAltitudeData: ogcAltitudeSamples.map(\.ogcValue)
        )
        ogcStartDate = nil
        return ogcRecord
    }

    func ogcStopSamplingOnDisappear() -> OGCRecord? {
        guard ogcIsRecording else {
            ogcStopTimer()
            ogcAltimeter.stopRelativeAltitudeUpdates()
            return nil
        }
        return ogcStopRecording()
    }

    func ogcAppendSample(hPa: Double, altitude: Double) {
        let ogcTime = Date().timeIntervalSince(ogcStartDate ?? Date())
        if ogcPressureSamples.count >= 100 {
            ogcPressureSamples.removeFirst()
        }
        if ogcAltitudeSamples.count >= 100 {
            ogcAltitudeSamples.removeFirst()
        }
        ogcPressureSamples.append(OGCSensorSample(ogcTime: ogcTime, ogcValue: hPa))
        ogcAltitudeSamples.append(OGCSensorSample(ogcTime: ogcTime, ogcValue: altitude))
        ogcLatestPressure = hPa
        ogcLatestAltitude = altitude
    }

    private func ogcStartTimer() {
        ogcStopTimer()
        let ogcNewTimer = Timer(
            timeInterval: 0.001,
            target: self,
            selector: #selector(ogcTimerTick),
            userInfo: nil,
            repeats: true
        )
        RunLoop.main.add(ogcNewTimer, forMode: .common)
        ogcTimer = ogcNewTimer
    }

    private func ogcStopTimer() {
        ogcTimer?.invalidate()
        ogcTimer = nil
    }

    @objc private func ogcTimerTick() {
        guard let ogcStartDate else { return }
        ogcElapsed = Date().timeIntervalSince(ogcStartDate)
    }

    private func ogcStartAltitudeUpdates() {
        ogcAltimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] ogcData, ogcError in
            if let ogcError {
                let ogcMessage = ogcError.localizedDescription
                Task { @MainActor [weak self] in
                    self?.ogcLogger.error("气压采样失败: \(ogcMessage, privacy: .public)")
                }
                return
            }
            guard let ogcData else { return }
            let ogcHPa = ogcData.pressure.doubleValue * 10.0
            let ogcAltitude = ogcData.relativeAltitude.doubleValue
            Task { @MainActor [weak self] in
                self?.ogcAppendSample(hPa: ogcHPa, altitude: ogcAltitude)
            }
        }
    }
}
