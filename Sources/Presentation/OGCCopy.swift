// Architecture: MVIStateMachine
// Layer: Presentation

import Foundation

/// 用户可见文案统一为简体中文。稳定键与需求文档 §14 对照，便于逐项核验。
enum OGCCopy {
    // MARK: 指南针
    static let ogcCompassUnknown = String(localized: "copy.compass.address.unknown")
    static let ogcCompassLongitude = String(localized: "copy.compass.readout.longitude")
    static let ogcCompassLatitude = String(localized: "copy.compass.readout.latitude")
    static let ogcCompassAltitude = String(localized: "copy.compass.readout.altitude")
    static let ogcCompassPressure = String(localized: "copy.compass.readout.pressure")

    static func ogcCompassDirection(_ ogcIndex: Int) -> String {
        switch ogcIndex {
        case 0: String(localized: "copy.compass.direction.0")
        case 1: String(localized: "copy.compass.direction.1")
        case 2: String(localized: "copy.compass.direction.2")
        case 3: String(localized: "copy.compass.direction.3")
        case 4: String(localized: "copy.compass.direction.4")
        case 5: String(localized: "copy.compass.direction.5")
        case 6: String(localized: "copy.compass.direction.6")
        default: String(localized: "copy.compass.direction.7")
        }
    }

    // MARK: 水平仪
    static let ogcLevelPitch = String(localized: "copy.level.pitch")
    static let ogcLevelRoll = String(localized: "copy.level.roll")

    // MARK: 天气
    static let ogcWeatherUnknown = String(localized: "copy.weather.address.unknown")
    static let ogcWeatherModeLive = String(localized: "copy.weather.mode.live")
    static let ogcWeatherModeAlert = String(localized: "copy.weather.mode.alert")
    static let ogcWeatherLayerPrecipitation = String(localized: "copy.weather.layer.precipitation")
    static let ogcWeatherLayerTemperature = String(localized: "copy.weather.layer.temperature")
    static let ogcWeatherLayerHumidity = String(localized: "copy.weather.layer.humidity")
    static let ogcWeatherLayerWind = String(localized: "copy.weather.layer.wind")
    static let ogcWeatherLayerFog = String(localized: "copy.weather.layer.fog")
    static let ogcWeatherLayerFire = String(localized: "copy.weather.layer.fire")
    static let ogcWeatherLayerThunder = String(localized: "copy.weather.layer.thunder")

    static func ogcWeatherLevel(_ ogcLevel: String) -> String {
        String(format: String(localized: "copy.weather.annotation.level"), ogcLevel)
    }

    // MARK: 气压记录
    static let ogcSensorPressurePlaceholder = String(localized: "copy.sensor.pressure.placeholder")
    static let ogcSensorAltitudePlaceholder = String(localized: "copy.sensor.altitude.placeholder")
    static let ogcSensorStart = String(localized: "copy.sensor.start")
    static let ogcSensorStop = String(localized: "copy.sensor.stop")
    static let ogcSensorHistory = String(localized: "copy.sensor.history")
    static let ogcSensorTimer = String(localized: "copy.sensor.timer")
    static let ogcSensorPressureTitle = String(localized: "copy.sensor.pressure.title")
    static let ogcSensorAltitudeTitle = String(localized: "copy.sensor.altitude.title")
    static let ogcSensorUnsupportedTitle = String(localized: "copy.sensor.unsupported.title")
    static let ogcSensorUnsupportedMessage = String(localized: "copy.sensor.unsupported.message")
    static let ogcSensorConfirm = String(localized: "copy.sensor.confirm")
    static let ogcSensorErrorSave = String(localized: "copy.sensor.error.save")
    static let ogcSensorErrorLoad = String(localized: "copy.sensor.error.load")

    // MARK: 水印
    static let ogcWatermarkLatitude = String(localized: "copy.watermark.latitude")
    static let ogcWatermarkLongitude = String(localized: "copy.watermark.longitude")
    static let ogcWatermarkBeijing = String(localized: "copy.watermark.location.beijing")
    static let ogcWatermarkDate = String(localized: "copy.watermark.date")
    static let ogcWatermarkTime = String(localized: "copy.watermark.time")
    static let ogcWatermarkLocationSample = String(localized: "copy.watermark.location.sample")
    static let ogcWatermarkCloudy = String(localized: "copy.watermark.weather.cloudy")
    static let ogcWatermarkDistrict = String(localized: "copy.watermark.location.district")
    static let ogcWatermarkWeatherPrefix = String(localized: "copy.watermark.weather.prefix")
    static let ogcWatermarkTemperaturePrefix = String(localized: "copy.watermark.temperature.prefix")
    static let ogcWatermarkWindPrefix = String(localized: "copy.watermark.wind.prefix")
    static let ogcWatermarkWindNorth = String(localized: "copy.watermark.wind.north")
    static let ogcWatermarkLocationPrefix = String(localized: "copy.watermark.location.prefix")
    static let ogcWatermarkSunny = String(localized: "copy.watermark.weather.sunny")
    static let ogcWatermarkLocationSample2 = String(localized: "copy.watermark.location.sample2")
    static let ogcWatermarkSwitch = String(localized: "copy.watermark.switch")
    static let ogcWatermarkSave = String(localized: "copy.watermark.save")
    static let ogcWatermarkPlaceholderCoordinate = String(localized: "copy.watermark.placeholder.coordinate")
    static let ogcWatermarkPlaceholderTemperature = String(localized: "copy.watermark.placeholder.temperature")
    static let ogcWatermarkPlaceholderWeather = String(localized: "copy.watermark.placeholder.weather")

    // MARK: 使用须知与评分
    static let ogcUsageTitle = String(localized: "copy.usage.title")
    static let ogcUsageBody = String(localized: "copy.usage.body")
    static let ogcUsageAgreement = String(localized: "copy.usage.link.agreement")
    static let ogcUsagePrivacy = String(localized: "copy.usage.link.privacy")
    static let ogcUsageAccept = String(localized: "copy.usage.accept")
    static let ogcUsageReject = String(localized: "copy.usage.reject")
    static let ogcRatingTitle = String(localized: "copy.rating.title")
    static let ogcRatingRate = String(localized: "copy.rating.rate")
    static let ogcRatingLater = String(localized: "copy.rating.later")

    // MARK: 引导与订阅
    static let ogcGuidePage1Title = String(localized: "copy.guide.page1.title")
    static let ogcGuidePage1Body = String(localized: "copy.guide.page1.body")
    static let ogcGuidePage2Title = String(localized: "copy.guide.page2.title")
    static let ogcGuidePage2Body = String(localized: "copy.guide.page2.body")
    static let ogcGuidePage3Title = String(localized: "copy.guide.page3.title")
    static let ogcGuidePage3Body = String(localized: "copy.guide.page3.body")
    static let ogcGuideContinue = String(localized: "copy.guide.continue")
    static let ogcPaywallTerms = String(localized: "copy.paywall.terms")
    static let ogcPaywallPrivacy = String(localized: "copy.paywall.privacy")
    static let ogcPaywallRestore = String(localized: "copy.paywall.restore")
    static let ogcPaywallDisclaimer = String(localized: "copy.paywall.trial.disclaimer")
    static let ogcPlanBenefits = String(localized: "copy.plan.benefits")
    static let ogcPlanWeekly = String(localized: "copy.plan.weekly")
    static let ogcPlanMonthly = String(localized: "copy.plan.monthly")
    static let ogcPlanQuarterly = String(localized: "copy.plan.quarterly")
    static let ogcPlanSuffixWeekly = String(localized: "copy.plan.suffix.weekly")
    static let ogcPlanOffer = String(localized: "copy.plan.weekly.offer")
    static let ogcPlanSubscribe = String(localized: "copy.plan.subscribe")

    static func ogcPlanTrialFree(_ ogcDays: Int, _ ogcPrice: String) -> String {
        String(format: String(localized: "copy.plan.trial.free"), String(ogcDays), ogcPrice)
    }

    // MARK: 设置
    static let ogcSettingsRow1 = String(localized: "copy.settings.row1")
    static let ogcSettingsRow2 = String(localized: "copy.settings.row2")
    static let ogcSettingsRow3 = String(localized: "copy.settings.row3")

    // MARK: 页签
    static let ogcTabCompass = "指南针"
    static let ogcTabLevel = "水平仪"
    static let ogcTabTimer = "计时器"
    static let ogcTabWeather = "天气地图"
    static let ogcTabWatermark = "水印相机"

    // MARK: 通用
    static let ogcLoading = "正在读取"
    static let ogcCameraStarting = "正在启动相机"
    static let ogcRetry = "重试"
    static let ogcBack = "返回"
    static let ogcSave = "保存"
    static let ogcCancel = "取消"
    static let ogcConfirm = "确定"
    static let ogcGoSettings = "去设置"
    static let ogcNoRecords = "暂无记录"
    static let ogcHistoryTitle = "历史记录"
    static let ogcRecordDetail = "记录详情"
    static let ogcDelete = "删除记录"
    static let ogcYearly = "年订阅"
    static let ogcYearlySuffix = "/年"
    static let ogcMemberCenter = "会员中心"
    static let ogcUnlockTitle = "解锁全部户外工具"
    static let ogcUnlockSubtitle = "天气图层、气压记录与水印相机，一次订阅全部可用。"
    static let ogcBenefitWeather = "解锁天气地图全部图层"
    static let ogcBenefitSensor = "解锁气压/海拔记录与历史"
    static let ogcBenefitWatermark = "解锁全部 8 种水印相机样式"
    static let ogcPurchaseUnavailable = "商品暂不可用，请稍后重试"
    static let ogcRestoreSuccess = "恢复购买成功"
    static let ogcRestoreFailed = "没有可恢复的有效订阅"
    static let ogcPurchaseFailed = "购买未完成，请稍后重试"
    static let ogcPhotoSaved = "照片保存成功"
    static let ogcPhotoSaveFailed = "照片保存失败："
    static let ogcCameraUnavailable = "相机不可用，请检查系统相机权限"
    static let ogcAlbumUnavailable = "无法访问系统相册，请在设置中允许添加照片"
    static let ogcNoAlerts = "暂无天气预警数据"
    static let ogcNoLayerData = "该图层暂无可用数据"
    static let ogcBackToLocation = "回到当前定位"
    static let ogcWeatherAlertTitle = "天气预警"
    static let ogcDocumentLoadFailed = "文档加载失败，请点击右上角刷新重试"
    static let ogcCameraTitle = "水印相机"
    static let ogcCapture = "拍照"
    static let ogcAlbum = "相册"
    static let ogcGateNotice = "订阅后可继续当前操作"
    static let ogcMotionUnavailable = "设备不支持运动传感器"
    static let ogcRelativeAltitude = "相对海拔"
    static let ogcTimerReset = "重置"
    static let ogcClear = "清空"
    static let ogcStart = "开始"
    static let ogcStop = "停止"
    static let ogcPurchasePending = "购买正在等待确认"
    static let ogcPurchaseSuccess = "订阅已生效"
    static let ogcTerms = "服务条款"
    static let ogcPrivacy = "隐私政策"
    static let ogcUserAgreement = "用户协议"
    static let ogcRefresh = "刷新"
}
