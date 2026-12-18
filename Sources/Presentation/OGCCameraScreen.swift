// Architecture: MVIStateMachine
// Layer: Presentation

import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

struct OGCCameraScreen: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @EnvironmentObject private var ogcFlow: OGCWatermarkFlow
    @StateObject private var ogcCamera = OGCCameraController()
    @State private var ogcOffset = CGSize(width: 25, height: 110)
    @State private var ogcBaseOffset = CGSize(width: 25, height: 110)
    @State private var ogcViewSize = CGSize.zero
    @State private var ogcSafeTop: CGFloat = 0
    @State private var ogcSafeBottom: CGFloat = 0
    @State private var ogcPickerItem: PhotosPickerItem?
    @State private var ogcToast: String?
    @State private var ogcIsWorking = false
    @State private var ogcShowDeniedAlert = false

    let ogcStyleIndex: Int
    let ogcGoBack: () -> Void
    let ogcOpenPreview: () -> Void

    private var ogcStyle: OGCWatermarkStyle {
        OGCWatermarkStyle(rawValue: ogcStyleIndex) ?? .ogcStyle0
    }

    private var ogcContent: OGCWatermarkContent {
        OGCWatermarkContent(
            ogcLatitude: ogcModel.ogcLocation.ogcCoordinate?.latitude,
            ogcLongitude: ogcModel.ogcLocation.ogcCoordinate?.longitude,
            ogcAddress: ogcModel.ogcLocation.ogcAddress,
            ogcDate: Date()
        )
    }

    private var ogcWatermarkRect: CGRect {
        CGRect(
            x: ogcOffset.width,
            y: ogcOffset.height + ogcSafeTop,
            width: 165,
            height: 128
        )
    }

    private var ogcFullViewSize: CGSize {
        CGSize(
            width: ogcViewSize.width,
            height: ogcViewSize.height + ogcSafeTop + ogcSafeBottom
        )
    }

    var body: some View {
        GeometryReader { ogcGeometry in
            ZStack {
                Color.black.ignoresSafeArea()

                OGCCameraPreviewView(ogcSession: ogcCamera.ogcSession)
                    .ignoresSafeArea()

                OGCWatermarkPanel(ogcStyle: ogcStyle, ogcContent: ogcContent)
                    .frame(width: 165, height: 128)
                    .offset(x: ogcOffset.width, y: ogcOffset.height)
                    .gesture(
                        DragGesture()
                            .onChanged { ogcValue in
                                ogcOffset = CGSize(
                                    width: ogcBaseOffset.width + ogcValue.translation.width,
                                    height: ogcBaseOffset.height + ogcValue.translation.height
                                )
                            }
                            .onEnded { _ in
                                ogcBaseOffset = ogcOffset
                            }
                    )
                    .accessibilityLabel("可拖动水印")

                VStack(spacing: 0) {
                    HStack {
                        Button(action: ogcGoBack) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.black.opacity(0.35), in: Circle())
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(OGCCopy.ogcBack)
                        .accessibilityIdentifier("camera_back")
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 4)

                    Spacer()

                    HStack(alignment: .center) {
                        PhotosPicker(selection: $ogcPickerItem, matching: .images) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 22, weight: .regular))
                                .foregroundStyle(.white)
                                .frame(width: 52, height: 52)
                                .background(Color.black.opacity(0.35), in: Circle())
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(OGCCopy.ogcAlbum)
                        .accessibilityIdentifier("camera_album")

                        Spacer()

                        Button {
                            ogcCapturePhoto()
                        } label: {
                            ZStack {
                                Circle()
                                    .stroke(Color.white, lineWidth: 4)
                                    .frame(width: 76, height: 76)
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 60, height: 60)
                                if ogcIsWorking {
                                    ProgressView()
                                        .tint(.black)
                                }
                            }
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(!ogcCamera.ogcIsConfigured || ogcIsWorking)
                        .accessibilityLabel(OGCCopy.ogcCapture)
                        .accessibilityIdentifier("camera_capture")

                        Spacer()

                        Button {
                            ogcCamera.ogcFlipCamera()
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath.camera")
                                .font(.system(size: 22, weight: .regular))
                                .foregroundStyle(.white)
                                .frame(width: 52, height: 52)
                                .background(Color.black.opacity(0.35), in: Circle())
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(!ogcCamera.ogcIsConfigured)
                        .accessibilityLabel(OGCCopy.ogcWatermarkSwitch)
                        .accessibilityIdentifier("camera_flip")
                    }
                    .padding(.horizontal, 34)
                    .padding(.bottom, 12)
                }

                if let ogcErrorMessage = ogcCamera.ogcErrorMessage {
                    VStack(spacing: 14) {
                        Text(ogcErrorMessage)
                            .font(.system(size: 15))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                        HStack(spacing: 12) {
                            if ogcCamera.ogcIsDenied {
                                Button(OGCCopy.ogcGoSettings) {
                                    if let ogcURL = URL(string: UIApplication.openSettingsURLString) {
                                        UIApplication.shared.open(ogcURL)
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                            } else {
                                Button(OGCCopy.ogcRetry) {
                                    ogcCamera.ogcStart()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                    .padding(20)
                    .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 8))
                } else if !ogcCamera.ogcIsConfigured {
                    ProgressView(OGCCopy.ogcCameraStarting)
                        .tint(.white)
                }

                if let ogcToast {
                    VStack {
                        Spacer()
                        Text(ogcToast)
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.78), in: Capsule())
                            .padding(.bottom, 100)
                    }
                    .transition(.opacity)
                }
            }
            .onAppear {
                ogcViewSize = ogcGeometry.size
                ogcSafeTop = ogcGeometry.safeAreaInsets.top
                ogcSafeBottom = ogcGeometry.safeAreaInsets.bottom
                ogcModel.ogcLocation.ogcStart()
                ogcModel.ogcLocation.ogcRequestLocationIfNeeded()
                ogcCamera.ogcStart()
            }
            .onChange(of: ogcGeometry.size) { ogcNewSize in
                ogcViewSize = ogcNewSize
            }
            .onDisappear {
                ogcCamera.ogcStop()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .alert("无法保存照片", isPresented: $ogcShowDeniedAlert) {
            Button(OGCCopy.ogcGoSettings) {
                if let ogcURL = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(ogcURL)
                }
            }
            Button(OGCCopy.ogcCancel, role: .cancel) {}
        } message: {
            Text(OGCCopy.ogcAlbumUnavailable)
        }
        .onChange(of: ogcPickerItem) { ogcItem in
            guard let ogcItem else { return }
            Task { await ogcLoadPickedPhoto(ogcItem) }
        }
    }

    private func ogcCapturePhoto() {
        guard !ogcIsWorking else { return }
        guard let ogcWatermark = ogcRenderWatermark() else {
            ogcShowToast("无法生成水印图片")
            return
        }
        ogcIsWorking = true
        let ogcFrame = ogcWatermarkRect
        let ogcSize = ogcFullViewSize
        ogcCamera.ogcCapture { ogcPhoto in
            let ogcComposed = OGCImageComposer.ogcComposite(
                ogcPhoto: ogcPhoto,
                ogcWatermark: ogcWatermark,
                ogcWatermarkFrame: ogcFrame,
                ogcViewSize: ogcSize
            )
            Task { await ogcSaveToAlbum(ogcComposed) }
        }
    }

    private func ogcLoadPickedPhoto(_ ogcItem: PhotosPickerItem) async {
        guard !ogcIsWorking else { return }
        ogcIsWorking = true
        defer {
            ogcIsWorking = false
            ogcPickerItem = nil
        }
        guard let ogcData = try? await ogcItem.loadTransferable(type: Data.self),
              let ogcPhoto = UIImage(data: ogcData),
              let ogcWatermark = ogcRenderWatermark() else {
            ogcShowToast("无法读取所选照片")
            return
        }
        let ogcComposed = OGCImageComposer.ogcComposite(
            ogcPhoto: ogcPhoto,
            ogcWatermark: ogcWatermark,
            ogcWatermarkFrame: ogcWatermarkRect,
            ogcViewSize: ogcFullViewSize
        )
        ogcFlow.ogcPreviewImage = ogcComposed
        ogcFlow.ogcPreviewDisplayImage = OGCImageComposer.ogcPreviewImage(ogcComposed)
        ogcOpenPreview()
    }

    private func ogcSaveToAlbum(_ ogcImage: UIImage) async {
        defer { ogcIsWorking = false }
        do {
            try await OGCPhotoSaver.ogcSave(ogcImage)
            ogcShowToast(OGCCopy.ogcPhotoSaved)
        } catch {
            if let ogcSaveError = error as? OGCPhotoSaveError,
               case .ogcDenied = ogcSaveError {
                ogcShowDeniedAlert = true
            } else {
                ogcShowToast(error.localizedDescription)
            }
        }
    }

    @MainActor
    private func ogcRenderWatermark() -> UIImage? {
        let ogcRenderer = ImageRenderer(
            content: OGCWatermarkPanel(ogcStyle: ogcStyle, ogcContent: ogcContent)
                .frame(width: 165, height: 128)
        )
        ogcRenderer.scale = 3
        return ogcRenderer.uiImage
    }

    private func ogcShowToast(_ ogcText: String) {
        ogcToast = ogcText
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if ogcToast == ogcText {
                ogcToast = nil
            }
        }
    }
}

struct OGCCameraPreviewView: UIViewRepresentable {
    let ogcSession: AVCaptureSession

    func makeUIView(context: Context) -> OGCVideoPreviewUIView {
        let ogcView = OGCVideoPreviewUIView()
        ogcView.ogcPreviewLayer.session = ogcSession
        ogcView.ogcPreviewLayer.videoGravity = .resizeAspectFill
        return ogcView
    }

    func updateUIView(_ ogcView: OGCVideoPreviewUIView, context: Context) {
        ogcView.ogcPreviewLayer.session = ogcSession
        ogcView.ogcPreviewLayer.videoGravity = .resizeAspectFill
    }
}

final class OGCVideoPreviewUIView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var ogcPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}

struct OGCPreviewScreen: View {
    @EnvironmentObject private var ogcFlow: OGCWatermarkFlow
    @State private var ogcToast: String?
    @State private var ogcIsSaving = false
    @State private var ogcShowDeniedAlert = false
    let ogcGoBack: () -> Void

    var body: some View {
        ZStack {
            OGCTheme.ogcBackground.ignoresSafeArea()

            if let ogcImage = ogcFlow.ogcPreviewDisplayImage ?? ogcFlow.ogcPreviewImage {
                Image(uiImage: ogcImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.vertical, 8)
            } else {
                Text("暂无成片")
                    .font(.system(size: 15))
                    .foregroundStyle(OGCTheme.ogcMuted)
            }

            VStack(spacing: 0) {
                HStack {
                    Button(action: ogcGoBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(OGCCopy.ogcBack)
                    .accessibilityIdentifier("preview_back")
                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.top, 2)

                Spacer()

                Button {
                    ogcSaveImage()
                } label: {
                    Text(OGCCopy.ogcWatermarkSave)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(ogcFlow.ogcPreviewImage == nil || ogcIsSaving)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .accessibilityIdentifier("preview_save")
            }

            if let ogcToast {
                VStack {
                    Spacer()
                    Text(ogcToast)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.78), in: Capsule())
                        .padding(.bottom, 92)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .alert("无法保存照片", isPresented: $ogcShowDeniedAlert) {
            Button(OGCCopy.ogcGoSettings) {
                if let ogcURL = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(ogcURL)
                }
            }
            Button(OGCCopy.ogcCancel, role: .cancel) {}
        } message: {
            Text(OGCCopy.ogcAlbumUnavailable)
        }
    }

    private func ogcSaveImage() {
        guard !ogcIsSaving, let ogcImage = ogcFlow.ogcPreviewImage else { return }
        ogcIsSaving = true
        Task { @MainActor in
            defer { ogcIsSaving = false }
            do {
                try await OGCPhotoSaver.ogcSave(ogcImage)
                ogcShowToast(OGCCopy.ogcPhotoSaved)
            } catch {
                if let ogcSaveError = error as? OGCPhotoSaveError,
                   case .ogcDenied = ogcSaveError {
                    ogcShowDeniedAlert = true
                } else {
                    ogcShowToast(error.localizedDescription)
                }
            }
        }
    }

    private func ogcShowToast(_ ogcText: String) {
        ogcToast = ogcText
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if ogcToast == ogcText {
                ogcToast = nil
            }
        }
    }
}
