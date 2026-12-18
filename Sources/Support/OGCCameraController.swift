// Architecture: MVIStateMachine
// Layer: Data

import AVFoundation
import Foundation
import UIKit
import os

/// 取景会话。AVFoundation 的会话配置放在主线程，照片回调从 AVFoundation 队列
/// 只把 Data 与错误文本交回 MainActor，避免在非隔离上下文访问界面状态。
@MainActor
final class OGCCameraController: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let ogcSession = AVCaptureSession()

    @Published private(set) var ogcIsConfigured = false
    @Published private(set) var ogcIsDenied = false
    @Published private(set) var ogcErrorMessage: String?
    @Published private(set) var ogcIsBackCamera = true
    @Published private(set) var ogcIsCapturing = false

    private let ogcPhotoOutput = AVCapturePhotoOutput()
    private var ogcVideoInput: AVCaptureDeviceInput?
    private var ogcCaptureCompletion: (@MainActor (UIImage) -> Void)?
    private var ogcDidRequestPermission = false
    private let ogcLogger = Logger(subsystem: "com.tracking.altitude.lunar", category: "camera")

    func ogcStart() {
        guard !ogcIsConfigured else { return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            ogcConfigureSession()
        case .notDetermined:
            guard !ogcDidRequestPermission else { return }
            ogcDidRequestPermission = true
            AVCaptureDevice.requestAccess(for: .video) { [weak self] ogcGranted in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if ogcGranted {
                        self.ogcConfigureSession()
                    } else {
                        self.ogcIsDenied = true
                        self.ogcErrorMessage = OGCCopy.ogcCameraUnavailable
                    }
                }
            }
        case .denied, .restricted:
            ogcIsDenied = true
            ogcErrorMessage = OGCCopy.ogcCameraUnavailable
        @unknown default:
            ogcIsDenied = true
            ogcErrorMessage = OGCCopy.ogcCameraUnavailable
        }
    }

    func ogcStop() {
        if ogcSession.isRunning {
            ogcSession.stopRunning()
        }
    }

    func ogcCapture(ogcCompletion: @escaping @MainActor (UIImage) -> Void) {
        guard ogcIsConfigured, !ogcIsCapturing else { return }
        ogcIsCapturing = true
        ogcCaptureCompletion = ogcCompletion
        let ogcSettings = AVCapturePhotoSettings()
        ogcSettings.flashMode = .off
        ogcPhotoOutput.capturePhoto(with: ogcSettings, delegate: self)
    }

    func ogcFlipCamera() {
        guard ogcIsConfigured, let ogcCurrentInput = ogcVideoInput else { return }
        let ogcTargetPosition: AVCaptureDevice.Position = ogcIsBackCamera ? .front : .back
        guard let ogcDevice = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: ogcTargetPosition
        ) else {
            ogcLogger.error("Unable to access camera")
            return
        }
        do {
            let ogcNewInput = try AVCaptureDeviceInput(device: ogcDevice)
            ogcSession.beginConfiguration()
            ogcSession.removeInput(ogcCurrentInput)
            if ogcSession.canAddInput(ogcNewInput) {
                ogcSession.addInput(ogcNewInput)
                ogcVideoInput = ogcNewInput
                ogcIsBackCamera.toggle()
            } else {
                ogcSession.addInput(ogcCurrentInput)
            }
            ogcSession.commitConfiguration()
        } catch {
            ogcLogger.error("Error flipping camera: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func ogcConfigureSession() {
        guard !ogcIsConfigured else { return }
        ogcSession.beginConfiguration()
        ogcSession.sessionPreset = .photo
        let ogcPosition: AVCaptureDevice.Position = ogcIsBackCamera ? .back : .front
        guard let ogcDevice = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: ogcPosition
        ) else {
            ogcSession.commitConfiguration()
            ogcErrorMessage = OGCCopy.ogcCameraUnavailable
            ogcLogger.error("Unable to access camera")
            return
        }
        do {
            let ogcInput = try AVCaptureDeviceInput(device: ogcDevice)
            if ogcSession.canAddInput(ogcInput) {
                ogcSession.addInput(ogcInput)
                ogcVideoInput = ogcInput
            } else {
                ogcLogger.error("Error setting up camera input: unable to add input")
            }
        } catch {
            ogcLogger.error("Error setting up camera input: \(error.localizedDescription, privacy: .public)")
            ogcErrorMessage = OGCCopy.ogcCameraUnavailable
        }
        if ogcSession.canAddOutput(ogcPhotoOutput) {
            ogcSession.addOutput(ogcPhotoOutput)
        }
        ogcSession.commitConfiguration()
        ogcSession.startRunning()
        ogcIsConfigured = ogcSession.inputs.isEmpty == false
    }

    // MARK: - AVCapturePhotoCaptureDelegate

    nonisolated func photoOutput(
        _ ogcOutput: AVCapturePhotoOutput,
        didFinishProcessingPhoto ogcPhoto: AVCapturePhoto,
        error ogcError: Error?
    ) {
        let ogcData = ogcPhoto.fileDataRepresentation()
        let ogcMessage = ogcError?.localizedDescription
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.ogcIsCapturing = false
            if let ogcMessage {
                self.ogcErrorMessage = "拍摄失败：\(ogcMessage)"
                self.ogcCaptureCompletion = nil
                return
            }
            guard let ogcData, let ogcImage = UIImage(data: ogcData) else {
                self.ogcErrorMessage = "无法生成照片数据"
                self.ogcCaptureCompletion = nil
                return
            }
            let ogcCompletion = self.ogcCaptureCompletion
            self.ogcCaptureCompletion = nil
            ogcCompletion?(ogcImage)
        }
    }
}
