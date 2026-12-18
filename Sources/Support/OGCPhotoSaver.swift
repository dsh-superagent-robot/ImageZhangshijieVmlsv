// Architecture: MVIStateMachine
// Layer: Data

import Photos
import UIKit

enum OGCPhotoSaveError: LocalizedError {
    case ogcDenied
    case ogcFailed(String)

    var errorDescription: String? {
        switch self {
        case .ogcDenied:
            OGCCopy.ogcAlbumUnavailable
        case .ogcFailed(let ogcMessage):
            "\(OGCCopy.ogcPhotoSaveFailed)\(ogcMessage)"
        }
    }
}

enum OGCPhotoSaver {
    static func ogcSave(_ ogcImage: UIImage) async throws {
        var ogcStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if ogcStatus == .notDetermined {
            ogcStatus = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        }
        guard ogcStatus == .authorized || ogcStatus == .limited else {
            throw OGCPhotoSaveError.ogcDenied
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: ogcImage)
            }
        } catch {
            throw OGCPhotoSaveError.ogcFailed(error.localizedDescription)
        }
    }
}

enum OGCImageComposer {
    /// 仅用于界面预览的降采样副本；导出仍使用原尺寸成片。
    static func ogcPreviewImage(_ ogcImage: UIImage, ogcMaxPixel: CGFloat = 1600) -> UIImage {
        let ogcLongSide = max(ogcImage.size.width, ogcImage.size.height)
        guard ogcLongSide > ogcMaxPixel, ogcLongSide > 0 else { return ogcImage }
        let ogcScale = ogcMaxPixel / ogcLongSide
        let ogcSize = CGSize(
            width: max(1, ogcImage.size.width * ogcScale),
            height: max(1, ogcImage.size.height * ogcScale)
        )
        let ogcFormat = UIGraphicsImageRendererFormat()
        ogcFormat.scale = 1
        ogcFormat.opaque = false
        return UIGraphicsImageRenderer(size: ogcSize, format: ogcFormat).image { _ in
            ogcImage.draw(in: CGRect(origin: .zero, size: ogcSize))
        }
    }

    /// 输出尺寸与倍率显式取自照片本身；不采用屏幕默认倍率，也不降低导出画质。
    static func ogcComposite(
        ogcPhoto: UIImage,
        ogcWatermark: UIImage,
        ogcWatermarkFrame: CGRect,
        ogcViewSize: CGSize
    ) -> UIImage {
        guard ogcViewSize.width > 0, ogcViewSize.height > 0 else { return ogcPhoto }
        let ogcFormat = UIGraphicsImageRendererFormat()
        ogcFormat.scale = ogcPhoto.scale
        ogcFormat.opaque = true
        let ogcRenderer = UIGraphicsImageRenderer(size: ogcPhoto.size, format: ogcFormat)
        return ogcRenderer.image { _ in
            ogcPhoto.draw(in: CGRect(origin: .zero, size: ogcPhoto.size))
            let ogcScaleX = ogcPhoto.size.width / ogcViewSize.width
            let ogcScaleY = ogcPhoto.size.height / ogcViewSize.height
            let ogcTarget = CGRect(
                x: ogcWatermarkFrame.minX * ogcScaleX,
                y: ogcWatermarkFrame.minY * ogcScaleY,
                width: ogcWatermarkFrame.width * ogcScaleX,
                height: ogcWatermarkFrame.height * ogcScaleY
            )
            ogcWatermark.draw(in: ogcTarget)
        }
    }
}
