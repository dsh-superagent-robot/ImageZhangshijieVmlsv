// Architecture: MVIStateMachine
// Layer: Data

import CoreMotion
import Foundation

/// 水平仪姿态采样。CMMotionManager 的回调投递到主 OperationQueue，
/// 这里只把提取出的两个角度值交回 MainActor 更新界面。
@MainActor
final class OGCMotionService: ObservableObject {
    @Published private(set) var ogcPitch = 0.0
    @Published private(set) var ogcRoll = 0.0
    @Published private(set) var ogcIsAvailable = true

    private let ogcManager = CMMotionManager()

    func ogcStart() {
        guard ogcManager.isDeviceMotionAvailable else {
            ogcIsAvailable = false
            print("Device motion is not available")
            return
        }
        ogcIsAvailable = true
        guard !ogcManager.isDeviceMotionActive else { return }
        ogcManager.deviceMotionUpdateInterval = 0.1
        ogcManager.startDeviceMotionUpdates(to: .main) { [weak self] ogcMotion, _ in
            guard let ogcMotion else { return }
            let ogcPitchValue = ogcMotion.attitude.pitch
            let ogcRollValue = ogcMotion.attitude.roll
            Task { @MainActor [weak self] in
                self?.ogcPitch = ogcPitchValue
                self?.ogcRoll = ogcRollValue
            }
        }
    }

    func ogcStop() {
        ogcManager.stopDeviceMotionUpdates()
    }
}
