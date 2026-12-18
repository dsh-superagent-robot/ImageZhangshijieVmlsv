// Architecture: MVIStateMachine
// Layer: Presentation

import Foundation
import MapKit
import SwiftUI
import os

final class OGCWeatherAnnotation: NSObject, MKAnnotation {
    enum Kind {
        case ogcCurrent
        case ogcLayer
    }

    let ogcKind: Kind
    @objc dynamic var coordinate: CLLocationCoordinate2D
    let title: String?
    let subtitle: String?
    let ogcSymbolName: String

    init(
        ogcKind: Kind,
        ogcCoordinate: CLLocationCoordinate2D,
        ogcTitle: String?,
        ogcSubtitle: String?,
        ogcSymbolName: String
    ) {
        self.ogcKind = ogcKind
        self.coordinate = ogcCoordinate
        self.title = ogcTitle
        self.subtitle = ogcSubtitle
        self.ogcSymbolName = ogcSymbolName
        super.init()
    }
}

@MainActor
final class OGCWeatherMapModel: ObservableObject {
    @Published var ogcSelectedLayer: OGCWeatherLayer = .ogcPrecipitation
    @Published private(set) var ogcPoints: [OGCWeatherPoint] = []
    @Published private(set) var ogcAlerts: [OGCWeatherAlert] = []
    @Published private(set) var ogcIsLoadingPoints = false
    @Published private(set) var ogcIsLoadingAlerts = false
    @Published private(set) var ogcLayerError: String?
    @Published private(set) var ogcAlertError: String?
    @Published private(set) var ogcFocusToken = UUID()

    private let ogcLogger = Logger(subsystem: "com.tracking.altitude.lunar", category: "weather")

    func ogcSelectLayer(_ ogcLayer: OGCWeatherLayer, ogcService: OGCWeatherService) {
        ogcSelectedLayer = ogcLayer
        ogcFocusToken = UUID()
        ogcPoints = []
        Task { await ogcLoadLayer(ogcService: ogcService) }
    }

    func ogcLoadLayer(ogcService: OGCWeatherService) async {
        guard !ogcIsLoadingPoints else { return }
        ogcIsLoadingPoints = true
        ogcLayerError = nil
        defer { ogcIsLoadingPoints = false }
        do {
            ogcPoints = try await ogcService.ogcFetchPoints(ogcLayer: ogcSelectedLayer)
            ogcFocusToken = UUID()
        } catch {
            ogcLayerError = error.localizedDescription
            ogcPoints = []
            ogcLogger.error("天气图层加载失败: \(error.localizedDescription, privacy: .public)")
        }
    }

    func ogcLoadAlerts(ogcService: OGCWeatherService) async {
        guard !ogcIsLoadingAlerts else { return }
        ogcIsLoadingAlerts = true
        ogcAlertError = nil
        defer { ogcIsLoadingAlerts = false }
        do {
            ogcAlerts = try await ogcService.ogcFetchAlerts()
        } catch {
            ogcAlertError = error.localizedDescription
            ogcLogger.error("天气预警加载失败: \(error.localizedDescription, privacy: .public)")
        }
    }

    func ogcRecenterFocus() {
        ogcFocusToken = UUID()
    }
}

struct OGCWeatherMapView: UIViewRepresentable {
    let ogcCoordinate: CLLocationCoordinate2D?
    let ogcPoints: [OGCWeatherPoint]
    let ogcFocusToken: UUID
    let ogcRecenterToken: UUID

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> MKMapView {
        let ogcMapView = MKMapView(frame: .zero)
        ogcMapView.delegate = context.coordinator
        ogcMapView.mapType = .standard
        ogcMapView.showsUserLocation = false
        ogcMapView.pointOfInterestFilter = .excludingAll
        ogcMapView.register(
            OGCWeatherBubbleAnnotationView.self,
            forAnnotationViewWithReuseIdentifier: OGCWeatherBubbleAnnotationView.ogcReuseID
        )
        return ogcMapView
    }

    func updateUIView(_ ogcMapView: MKMapView, context: Context) {
        context.coordinator.ogcUpdate(
            ogcMapView,
            ogcCoordinate: ogcCoordinate,
            ogcPoints: ogcPoints,
            ogcFocusToken: ogcFocusToken,
            ogcRecenterToken: ogcRecenterToken
        )
    }

    @MainActor
    final class Coordinator: NSObject, MKMapViewDelegate {
        private var ogcCurrentAnnotation: OGCWeatherAnnotation?
        private var ogcLayerAnnotations: [OGCWeatherAnnotation] = []
        private var ogcDidSetInitialRegion = false
        private var ogcLastFocusToken: UUID?
        private var ogcLastRecenterToken: UUID?
        private var ogcLastSignature = ""

        func ogcUpdate(
            _ ogcMapView: MKMapView,
            ogcCoordinate: CLLocationCoordinate2D?,
            ogcPoints: [OGCWeatherPoint],
            ogcFocusToken: UUID,
            ogcRecenterToken: UUID
        ) {
            if let ogcCoordinate {
                if let ogcCurrentAnnotation {
                    UIView.animate(withDuration: 0.3) {
                        ogcCurrentAnnotation.coordinate = ogcCoordinate
                    }
                } else {
                    let ogcAnnotation = OGCWeatherAnnotation(
                        ogcKind: .ogcCurrent,
                        ogcCoordinate: ogcCoordinate,
                        ogcTitle: "当前位置",
                        ogcSubtitle: nil,
                        ogcSymbolName: "location.fill"
                    )
                    ogcCurrentAnnotation = ogcAnnotation
                    ogcMapView.addAnnotation(ogcAnnotation)
                }

                if !ogcDidSetInitialRegion {
                    ogcDidSetInitialRegion = true
                    ogcMapView.setRegion(Self.ogcRegion(ogcCoordinate), animated: true)
                }

                if ogcLastRecenterToken != ogcRecenterToken {
                    ogcLastRecenterToken = ogcRecenterToken
                    ogcMapView.setRegion(Self.ogcRegion(ogcCoordinate), animated: true)
                }
            }

            let ogcSignature = ogcPoints.map(\.ogcID.uuidString).joined(separator: ",")
            let ogcFocusChanged = ogcLastFocusToken != ogcFocusToken
            if ogcFocusChanged || ogcSignature != ogcLastSignature {
                ogcLastFocusToken = ogcFocusToken
                ogcLastSignature = ogcSignature
                ogcMapView.removeAnnotations(ogcLayerAnnotations)
                ogcLayerAnnotations = ogcPoints.map { ogcPoint in
                    OGCWeatherAnnotation(
                        ogcKind: .ogcLayer,
                        ogcCoordinate: CLLocationCoordinate2D(
                            latitude: ogcPoint.ogcLatitude,
                            longitude: ogcPoint.ogcLongitude
                        ),
                        ogcTitle: ogcPoint.ogcTitle,
                        ogcSubtitle: ogcPoint.ogcLevel,
                        ogcSymbolName: "cloud.fill"
                    )
                }
                ogcMapView.addAnnotations(ogcLayerAnnotations)
                if ogcFocusChanged, !ogcLayerAnnotations.isEmpty {
                    ogcMapView.showAnnotations(ogcLayerAnnotations, animated: true)
                }
            }
        }

        private static func ogcRegion(_ ogcCoordinate: CLLocationCoordinate2D) -> MKCoordinateRegion {
            MKCoordinateRegion(
                center: ogcCoordinate,
                latitudinalMeters: 500,
                longitudinalMeters: 500
            )
        }

        func mapView(_ ogcMapView: MKMapView, viewFor ogcAnnotation: MKAnnotation) -> MKAnnotationView? {
            guard let ogcWeatherAnnotation = ogcAnnotation as? OGCWeatherAnnotation else { return nil }
            switch ogcWeatherAnnotation.ogcKind {
            case .ogcCurrent:
                let ogcIdentifier = "ogc.current.pin"
                let ogcView = ogcMapView.dequeueReusableAnnotationView(withIdentifier: ogcIdentifier)
                    as? MKMarkerAnnotationView
                    ?? MKMarkerAnnotationView(annotation: ogcAnnotation, reuseIdentifier: ogcIdentifier)
                ogcView.annotation = ogcAnnotation
                ogcView.canShowCallout = true
                ogcView.markerTintColor = .systemBlue
                ogcView.glyphImage = UIImage(systemName: "location.fill")
                return ogcView
            case .ogcLayer:
                let ogcView = ogcMapView.dequeueReusableAnnotationView(
                    withIdentifier: OGCWeatherBubbleAnnotationView.ogcReuseID,
                    for: ogcAnnotation
                ) as? OGCWeatherBubbleAnnotationView
                    ?? OGCWeatherBubbleAnnotationView(
                        annotation: ogcAnnotation,
                        reuseIdentifier: OGCWeatherBubbleAnnotationView.ogcReuseID
                    )
                ogcView.annotation = ogcAnnotation
                ogcView.ogcConfigure(
                    ogcLevel: ogcWeatherAnnotation.subtitle ?? "1",
                    ogcSymbolName: ogcWeatherAnnotation.ogcSymbolName
                )
                return ogcView
            }
        }
    }
}

final class OGCWeatherBubbleAnnotationView: MKAnnotationView {
    static let ogcReuseID = "ogc.weather.bubble"

    private let ogcLabel = UILabel()
    private let ogcIcon = UIImageView()
    private let ogcBackground = UIView()

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        ogcFrameSetup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        ogcFrameSetup()
    }

    private func ogcFrameSetup() {
        frame = CGRect(x: 0, y: 0, width: 74, height: 34)
        centerOffset = CGPoint(x: 0, y: -17)
        backgroundColor = .clear
        ogcBackground.backgroundColor = UIColor(red: 42 / 255, green: 42 / 255, blue: 42 / 255, alpha: 0.9)
        ogcBackground.layer.cornerRadius = 6
        ogcBackground.frame = bounds
        ogcBackground.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(ogcBackground)

        ogcIcon.tintColor = .white
        ogcIcon.contentMode = .scaleAspectFit
        ogcIcon.frame = CGRect(x: 7, y: 9, width: 15, height: 15)
        addSubview(ogcIcon)

        ogcLabel.textColor = .white
        ogcLabel.font = .systemFont(ofSize: 11, weight: .medium)
        ogcLabel.frame = CGRect(x: 26, y: 0, width: 44, height: 34)
        addSubview(ogcLabel)
        displayPriority = .required
        canShowCallout = false
    }

    func ogcConfigure(ogcLevel: String, ogcSymbolName: String) {
        ogcIcon.image = UIImage(systemName: ogcSymbolName)
        ogcLabel.text = OGCCopy.ogcWeatherLevel(ogcLevel)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        ogcLabel.text = nil
        ogcIcon.image = nil
    }
}
