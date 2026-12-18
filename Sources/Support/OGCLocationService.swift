// Architecture: MVIStateMachine
// Layer: Data

import CoreLocation
import CoreMotion
import Foundation
import os

/// 共享定位与方向采样。定位只取一次；方向可持续更新；气压只取一次。
/// CoreLocation / CoreMotion 的回调在主 RunLoop 上触发，所有 UI 状态更新都回到 MainActor。
@MainActor
final class OGCLocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var ogcCoordinate: CLLocationCoordinate2D?
    @Published private(set) var ogcAltitude: Double?
    @Published private(set) var ogcHeading: Double?
    @Published private(set) var ogcAddress = OGCCopy.ogcCompassUnknown
    @Published private(set) var ogcAuthorization: CLAuthorizationStatus = .notDetermined
    @Published private(set) var ogcPressureHPa: Double?
    @Published private(set) var ogcHeadingAvailable = CLLocationManager.headingAvailable()

    private let ogcManager = CLLocationManager()
    private let ogcAltimeter = CMAltimeter()
    private var ogcDidStart = false
    private var ogcDidSampleLocation = false
    private var ogcHeadingActive = false
    private var ogcIsGeocoding = false
    private var ogcDidSamplePressure = false
    private var ogcGeocoder: CLGeocoder?
    private let ogcLogger = Logger(subsystem: "com.tracking.altitude.lunar", category: "location")

    override init() {
        super.init()
        ogcManager.delegate = self
        ogcManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func ogcStart() {
        if !ogcDidStart {
            ogcDidStart = true
            if ogcManager.authorizationStatus == .notDetermined {
                ogcManager.requestWhenInUseAuthorization()
            }
        }
        ogcStartSamplingIfAuthorized()
        ogcStartPressureOnce()
    }

    func ogcStartHeadingUpdates() {
        ogcHeadingActive = true
        ogcStartHeadingIfNeeded()
    }

    func ogcStopHeadingUpdates() {
        ogcHeadingActive = false
        ogcManager.stopUpdatingHeading()
    }

    func ogcRequestLocationIfNeeded() {
        guard !ogcDidSampleLocation else { return }
        guard ogcManager.authorizationStatus == .authorizedWhenInUse
                || ogcManager.authorizationStatus == .authorizedAlways else { return }
        guard CLLocationManager.locationServicesEnabled() else { return }
        ogcManager.startUpdatingLocation()
    }

    private func ogcStartSamplingIfAuthorized() {
        let ogcStatus = ogcManager.authorizationStatus
        ogcAuthorization = ogcStatus
        guard ogcStatus == .authorizedWhenInUse || ogcStatus == .authorizedAlways else {
            return
        }
        guard CLLocationManager.locationServicesEnabled() else { return }
        if !ogcDidSampleLocation {
            ogcManager.startUpdatingLocation()
        }
        ogcStartHeadingIfNeeded()
    }

    private func ogcStartHeadingIfNeeded() {
        guard ogcHeadingActive, ogcHeadingAvailable else { return }
        let ogcStatus = ogcManager.authorizationStatus
        guard ogcStatus == .authorizedWhenInUse || ogcStatus == .authorizedAlways else { return }
        ogcManager.startUpdatingHeading()
    }

    private func ogcStartPressureOnce() {
        guard !ogcDidSamplePressure else { return }
        guard CMAltimeter.isRelativeAltitudeAvailable() else { return }
        ogcDidSamplePressure = true
        ogcAltimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] ogcData, _ in
            guard let ogcData else { return }
            let ogcHPa = ogcData.pressure.doubleValue * 10.0
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.ogcPressureHPa == nil {
                    self.ogcPressureHPa = ogcHPa
                }
                self.ogcAltimeter.stopRelativeAltitudeUpdates()
            }
        }
    }

    private func ogcHandleAuthorization(_ ogcStatus: CLAuthorizationStatus) {
        ogcAuthorization = ogcStatus
        if ogcStatus == .denied || ogcStatus == .restricted {
            ogcManager.stopUpdatingLocation()
            ogcManager.stopUpdatingHeading()
            return
        }
        if ogcStatus == .authorizedWhenInUse || ogcStatus == .authorizedAlways {
            ogcStartSamplingIfAuthorized()
            ogcStartPressureOnce()
        }
    }

    private func ogcHandleLocation(latitude: Double, longitude: Double, altitude: Double) {
        guard !ogcDidSampleLocation else { return }
        ogcDidSampleLocation = true
        ogcManager.stopUpdatingLocation()
        ogcCoordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        ogcAltitude = altitude
        ogcReverseGeocodeIfNeeded()
    }

    private func ogcHandleHeading(_ ogcNewHeading: CLHeading) {
        guard ogcNewHeading.headingAccuracy >= 0 else { return }
        ogcHeading = ogcNewHeading.magneticHeading
    }

    private func ogcReverseGeocodeIfNeeded() {
        guard ogcIsGeocoding == false else { return }
        guard ogcAddress == OGCCopy.ogcCompassUnknown else { return }
        guard let ogcCoordinate else { return }
        ogcIsGeocoding = true
        let ogcGeocoder = CLGeocoder()
        self.ogcGeocoder = ogcGeocoder
        let ogcLocation = CLLocation(latitude: ogcCoordinate.latitude, longitude: ogcCoordinate.longitude)
        ogcGeocoder.reverseGeocodeLocation(ogcLocation) { [weak self] ogcPlacemarks, ogcError in
            if let ogcError {
                Task { @MainActor [weak self] in
                    self?.ogcLogger.error("反向地理编码失败: \(ogcError.localizedDescription, privacy: .public)")
                    self?.ogcIsGeocoding = false
                    self?.ogcGeocoder = nil
                }
                return
            }
            let ogcResolved = Self.ogcComposeAddress(ogcPlacemarks?.first)
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.ogcIsGeocoding = false
                self.ogcGeocoder = nil
                if let ogcResolved {
                    self.ogcAddress = ogcResolved
                }
            }
        }
    }

    nonisolated private static func ogcComposeAddress(_ ogcPlacemark: CLPlacemark?) -> String? {
        guard let ogcPlacemark else { return nil }
        let ogcParts = [
            ogcPlacemark.locality,
            ogcPlacemark.subLocality,
            ogcPlacemark.thoroughfare,
            ogcPlacemark.subThoroughfare
        ].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        var ogcUnique: [String] = []
        for ogcPart in ogcParts where ogcUnique.last != ogcPart {
            ogcUnique.append(ogcPart)
        }
        let ogcAddress = ogcUnique.joined(separator: "")
        return ogcAddress.isEmpty ? (ogcPlacemark.name?.trimmingCharacters(in: .whitespacesAndNewlines)) : ogcAddress
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ ogcManager: CLLocationManager) {
        let ogcStatus = ogcManager.authorizationStatus
        Task { @MainActor [weak self] in
            self?.ogcHandleAuthorization(ogcStatus)
        }
    }

    nonisolated func locationManager(_ ogcManager: CLLocationManager, didUpdateLocations ogcLocations: [CLLocation]) {
        guard let ogcLocation = ogcLocations.last else { return }
        let ogcLatitude = ogcLocation.coordinate.latitude
        let ogcLongitude = ogcLocation.coordinate.longitude
        let ogcAltitude = ogcLocation.altitude
        Task { @MainActor [weak self] in
            self?.ogcHandleLocation(
                latitude: ogcLatitude,
                longitude: ogcLongitude,
                altitude: ogcAltitude
            )
        }
    }

    nonisolated func locationManager(_ ogcManager: CLLocationManager, didUpdateHeading ogcNewHeading: CLHeading) {
        let ogcHeadingValue = ogcNewHeading.magneticHeading
        let ogcAccuracy = ogcNewHeading.headingAccuracy
        Task { @MainActor [weak self] in
            guard let self, ogcAccuracy >= 0 else { return }
            self.ogcHeading = ogcHeadingValue
        }
    }

    nonisolated func locationManager(_ ogcManager: CLLocationManager, didFailWithError ogcError: Error) {
        let ogcMessage = ogcError.localizedDescription
        Task { @MainActor [weak self] in
            self?.ogcLogger.error("定位失败: \(ogcMessage, privacy: .public)")
        }
    }
}
