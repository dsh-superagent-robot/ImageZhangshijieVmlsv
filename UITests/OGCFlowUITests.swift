// Architecture: MVIStateMachine
// Layer: UI Tests

import XCTest

@MainActor
final class OGCFlowUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        addUIInterruptionMonitor(withDescription: "system permissions") { ogcAlert in
            for ogcLabel in ["使用App时允许", "允许一次", "允许", "好", "Allow While Using App", "Allow Once", "Allow", "OK"] {
                let ogcButton = ogcAlert.buttons[ogcLabel]
                if ogcButton.exists {
                    ogcButton.tap()
                    return true
                }
            }
            return false
        }
    }

    private func ogcLaunch(ogcReset: Bool, ogcEntitled: Bool) -> XCUIApplication {
        let ogcApp = XCUIApplication()
        var ogcArguments: [String] = []
        if ogcReset { ogcArguments.append("-ogcUITestReset") }
        if ogcEntitled { ogcArguments.append("-ogcUITestEntitled") }
        ogcApp.launchArguments = ogcArguments
        ogcApp.launch()
        return ogcApp
    }

    private func ogcWait(_ ogcElement: XCUIElement, _ ogcTimeout: TimeInterval = 25, _ ogcMessage: String) {
        XCTAssertTrue(ogcElement.waitForExistence(timeout: ogcTimeout), ogcMessage)
    }

    private func ogcAttach(_ ogcApp: XCUIApplication, _ ogcName: String) {
        let ogcAttachment = XCTAttachment(screenshot: ogcApp.screenshot())
        ogcAttachment.name = ogcName
        ogcAttachment.lifetime = .keepAlways
        add(ogcAttachment)
    }

    private func ogcFinishOnboarding(_ ogcApp: XCUIApplication, ogcDismissSubscription: Bool) {
        let ogcContinue = ogcApp.buttons["onboarding_continue"]
        ogcWait(ogcContinue, 30, "首次引导第 1 页未出现")
        ogcAttach(ogcApp, "01-onboarding-page1")
        ogcContinue.tap()

        ogcWait(ogcApp.staticTexts["水印相机"].firstMatch, 10, "首次引导第 2 页未出现")
        ogcAttach(ogcApp, "02-onboarding-page2")
        ogcApp.buttons["onboarding_continue"].tap()

        ogcWait(ogcApp.staticTexts["解锁全部户外工具"].firstMatch, 10, "引导订阅页未出现")
        ogcAttach(ogcApp, "03-onboarding-subscription")
        if ogcDismissSubscription {
            let ogcClose = ogcApp.buttons["subscription_close"]
            ogcWait(ogcClose, 10, "引导订阅页缺少关闭按钮")
            ogcClose.tap()
        }
    }

    private func ogcAcceptUsage(_ ogcApp: XCUIApplication) {
        let ogcAccept = ogcApp.buttons["usage_accept"]
        ogcWait(ogcAccept, 10, "首次使用须知未出现")
        ogcAttach(ogcApp, "04-usage-notice")
        ogcAccept.tap()
        ogcWait(ogcApp.buttons["tab_0"], 10, "主界面页签栏未出现")
        let ogcLater = ogcApp.buttons["rating_later"]
        if ogcLater.waitForExistence(timeout: 3) {
            ogcLater.tap()
        }
    }

    private func ogcClosePaywall(_ ogcApp: XCUIApplication, ogcName: String) {
        let ogcClose = ogcApp.buttons["subscription_close"]
        ogcWait(ogcClose, 10, "\(ogcName) 未展示全屏订阅页")
        ogcAttach(ogcApp, ogcName)
        ogcClose.tap()
    }

    // MARK: - 未订阅流程

    func testUnsubscribedOnboardingTabsAndGates() {
        let ogcApp = ogcLaunch(ogcReset: true, ogcEntitled: false)
        ogcFinishOnboarding(ogcApp, ogcDismissSubscription: true)
        ogcAcceptUsage(ogcApp)

        XCTAssertTrue(ogcApp.staticTexts["指南针"].firstMatch.exists)
        ogcAttach(ogcApp, "10-compass")

        let ogcDirection = ogcApp.staticTexts["compass_direction"]
        ogcWait(ogcDirection, 10, "指南针方向文本缺失")
        XCTAssertTrue(ogcDirection.label.contains("°"))
        for ogcIdentifier in ["compass_longitude", "compass_latitude", "compass_altitude", "compass_pressure"] {
            XCTAssertTrue(ogcApp.staticTexts[ogcIdentifier].exists, "指南针读数缺失：\(ogcIdentifier)")
        }
        XCTAssertTrue(ogcApp.staticTexts["compass_address"].exists)

        ogcApp.buttons["tab_1"].tap()
        ogcApp.tap()
        XCTAssertTrue(
            ogcApp.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "前后倾斜")).firstMatch
                .waitForExistence(timeout: 5)
        )
        ogcAttach(ogcApp, "11-level")

        ogcApp.buttons["tab_2"].tap()
        ogcWait(ogcApp.staticTexts["sensor_timer"], 10, "记录页计时器缺失")
        XCTAssertEqual(ogcApp.staticTexts["sensor_timer"].label, "00:00:00.000")
        ogcApp.buttons["sensor_record"].tap()
        ogcClosePaywall(ogcApp, ogcName: "12-sensor-gate")
        XCTAssertEqual(ogcApp.staticTexts["sensor_timer"].label, "00:00:00.000")
        XCTAssertEqual(ogcApp.buttons["sensor_record"].label, "开始记录")
        ogcAttach(ogcApp, "13-sensor-after-gate-close")

        ogcApp.buttons["tab_3"].tap()
        ogcWait(ogcApp.staticTexts["weather_address"], 10, "天气地图地址缺失")
        ogcApp.tap()
        ogcAttach(ogcApp, "14-weather-map")
        ogcApp.buttons["weather_layer_ogcPrecipitation"].tap()
        ogcClosePaywall(ogcApp, ogcName: "15-weather-layer-gate")
        ogcApp.buttons["weather_mode_alert"].tap()
        ogcClosePaywall(ogcApp, ogcName: "16-weather-alert-gate")
        ogcAttach(ogcApp, "17-weather-after-gate-close")

        ogcApp.buttons["tab_4"].tap()
        let ogcStyles = ogcApp.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "watermark_style_"))
        XCTAssertEqual(ogcStyles.count, 8, "水印样式格数量必须为 8")
        ogcAttach(ogcApp, "18-watermark-list")
        ogcApp.buttons["watermark_style_0"].tap()
        ogcClosePaywall(ogcApp, ogcName: "19-watermark-gate")
        XCTAssertEqual(ogcStyles.count, 8, "关闭订阅页后不应误跳转取景页")

        ogcApp.buttons["tab_0"].tap()
        ogcApp.buttons["compass_settings"].tap()
        ogcWait(ogcApp.buttons["settings_terms"], 10, "设置页未出现")
        ogcAttach(ogcApp, "20-settings")
        ogcApp.buttons["settings_terms"].tap()
        ogcWait(ogcApp.buttons["document_back"], 15, "用户协议未打开")
        ogcAttach(ogcApp, "21-user-agreement")
        ogcApp.buttons["document_back"].tap()
        ogcWait(ogcApp.buttons["settings_privacy"], 10, "关闭协议后未回到设置页")
        ogcApp.buttons["nav_back"].tap()
        ogcWait(ogcApp.buttons["compass_settings"], 10, "设置页返回失败")

        ogcApp.terminate()
        ogcApp.launchArguments = []
        ogcApp.launch()
        ogcWait(ogcApp.buttons["subscription_close"], 20, "未订阅回访时应出现启动订阅页")
        XCTAssertFalse(ogcApp.staticTexts["应用使用须知"].exists, "已同意后不应重复出现使用须知")
        XCTAssertFalse(ogcApp.buttons["onboarding_continue"].exists, "完成引导后重启不应再次进入引导")
        ogcAttach(ogcApp, "22-startup-paywall")
        ogcApp.buttons["subscription_close"].tap()
        ogcWait(ogcApp.buttons["tab_0"], 10, "关闭启动订阅页后未回到主界面")
    }



    // MARK: - 相册选图与预览保存

    func testWatermarkAlbumPreviewAndSave() {
        let ogcApp = ogcLaunch(ogcReset: true, ogcEntitled: true)
        ogcFinishOnboarding(ogcApp, ogcDismissSubscription: true)
        ogcAcceptUsage(ogcApp)

        ogcApp.buttons["tab_4"].tap()
        ogcApp.buttons["watermark_style_0"].tap()
        ogcWait(ogcApp.buttons["camera_capture"], 15, "取景页未出现")
        ogcApp.buttons["camera_album"].tap()

        let ogcPicker = ogcApp.scrollViews["content_scroll_view"]
        XCTAssertTrue(ogcPicker.waitForExistence(timeout: 10), "系统相册选择器未出现")
        ogcAttach(ogcApp, "50-photo-picker")
        let ogcCell = ogcApp.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(ogcCell.waitForExistence(timeout: 5), "系统相册没有可选照片")
        ogcCell.tap()

        let ogcSave = ogcApp.buttons["preview_save"]
        XCTAssertTrue(ogcSave.waitForExistence(timeout: 15), "选图后未进入成片预览页")
        ogcAttach(ogcApp, "51-photo-preview")
        ogcSave.tap()

        let ogcToast = ogcApp.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "照片保存成功")
        ).firstMatch
        XCTAssertTrue(ogcToast.waitForExistence(timeout: 10), "保存后未出现成功提示")
        ogcAttach(ogcApp, "52-photo-saved")
    }



    // MARK: - 订阅页一屏布局

    private func ogcAssertSubscriptionFits(_ ogcApp: XCUIApplication, _ ogcName: String) {
        let ogcScreen = ogcApp.windows.firstMatch.frame
        let ogcRequired = [
            "subscription_close",
            "subscription_subscribe",
            "subscription_restore",
            "subscription_terms",
            "subscription_privacy",
            "subscription_trial",
            "subscription_disclaimer"
        ]
        for ogcIdentifier in ogcRequired {
            let ogcElement = ogcApp.descendants(matching: .any)
                .matching(identifier: ogcIdentifier)
                .firstMatch
            ogcWait(ogcElement, 10, "\(ogcName) 缺少 \(ogcIdentifier)")
            XCTAssertTrue(
                ogcScreen.contains(ogcElement.frame),
                "\(ogcName) 的 \(ogcIdentifier) 超出屏幕"
            )
        }
        for ogcIdentifier in ["subscription_close", "subscription_subscribe", "subscription_restore"] {
            XCTAssertTrue(
                ogcApp.buttons[ogcIdentifier].isHittable,
                "\(ogcName) 的 \(ogcIdentifier) 不可点击"
            )
        }
        ogcAttach(ogcApp, ogcName)
    }

    func testSubscriptionPagesFitScreen() {
        let ogcApp = ogcLaunch(ogcReset: true, ogcEntitled: false)
        let ogcContinue = ogcApp.buttons["onboarding_continue"]
        ogcWait(ogcContinue, 30, "首次引导第 1 页未出现")
        ogcContinue.tap()
        ogcWait(ogcApp.staticTexts["水印相机"].firstMatch, 10, "首次引导第 2 页未出现")
        ogcApp.buttons["onboarding_continue"].tap()
        ogcWait(ogcApp.staticTexts["解锁全部户外工具"].firstMatch, 10, "引导订阅页未出现")
        ogcAssertSubscriptionFits(ogcApp, "60-onboarding-subscription-fit")
        ogcApp.buttons["subscription_close"].tap()
        ogcAcceptUsage(ogcApp)

        ogcApp.buttons["compass_settings"].tap()
        ogcWait(ogcApp.buttons["settings_membership"], 10, "设置页未出现")
        ogcApp.buttons["settings_membership"].tap()
        ogcWait(ogcApp.buttons["subscription_close"], 10, "会员中心订阅页未出现")
        ogcAssertSubscriptionFits(ogcApp, "61-member-subscription-fit")
        ogcApp.buttons["subscription_close"].tap()
        ogcWait(ogcApp.buttons["settings_membership"], 10, "关闭订阅页后未回到设置页")
    }

    // MARK: - 历史记录（预置记录文件）

    func testSeededHistoryRowsAndSwipeDelete() {
        let ogcApp = ogcLaunch(ogcReset: true, ogcEntitled: true)
        ogcFinishOnboarding(ogcApp, ogcDismissSubscription: true)
        ogcAcceptUsage(ogcApp)

        ogcApp.buttons["tab_2"].tap()
        ogcApp.buttons["sensor_history"].tap()
        ogcWait(ogcApp.buttons["nav_back"], 10, "历史记录页未打开")

        let ogcRow = ogcApp.buttons.matching(
            NSPredicate(format: "label CONTAINS %@", "2026.12.14")
        ).firstMatch
        ogcWait(ogcRow, 10, "历史记录行未出现")
        XCTAssertEqual(ogcRow.frame.height, 92, accuracy: 1.0, "历史记录行高必须为 92 pt")
        XCTAssertTrue(ogcRow.label.contains("01:01:01.500"), "历史记录行缺少时长说明")
        ogcAttach(ogcApp, "40-history-populated")

        ogcRow.swipeLeft()
        let ogcDelete = ogcApp.buttons.matching(
            NSPredicate(format: "label CONTAINS %@", "删除记录")
        ).firstMatch
        ogcWait(ogcDelete, 5, "左滑未出现删除按钮")
        ogcDelete.tap()
        XCTAssertFalse(ogcRow.waitForExistence(timeout: 5), "删除后记录行仍存在")
        ogcAttach(ogcApp, "41-history-after-delete")

        ogcApp.buttons["nav_back"].tap()
        ogcWait(ogcApp.buttons["sensor_record"], 10, "历史记录返回失败")
    }

    // MARK: - 已订阅流程

    func testEntitledFeaturesAndSubscriptionContent() {
        let ogcApp = ogcLaunch(ogcReset: true, ogcEntitled: true)
        ogcFinishOnboarding(ogcApp, ogcDismissSubscription: true)
        ogcAcceptUsage(ogcApp)

        ogcApp.buttons["tab_4"].tap()
        ogcApp.buttons["watermark_style_0"].tap()
        ogcWait(ogcApp.buttons["camera_capture"], 15, "已订阅点击水印样式应进入取景页")
        XCTAssertTrue(ogcApp.buttons["camera_back"].exists, "取景页缺少返回入口")
        XCTAssertFalse(ogcApp.buttons["tab_0"].exists, "二级取景页不应显示页签栏")
        ogcAttach(ogcApp, "30-watermark-camera")
        ogcApp.buttons["camera_back"].tap()
        ogcWait(ogcApp.buttons["watermark_style_1"], 10, "取景页返回失败")

        ogcApp.buttons["tab_2"].tap()
        ogcApp.buttons["sensor_record"].tap()
        let ogcUnsupported = ogcApp.alerts.firstMatch
        if ogcUnsupported.waitForExistence(timeout: 2) {
            ogcAttach(ogcApp, "31-sensor-unsupported")
            ogcUnsupported.buttons["确定"].tap()
            ogcApp.buttons["sensor_history"].tap()
            ogcWait(ogcApp.buttons["nav_back"], 10, "历史记录页未打开")
            ogcAttach(ogcApp, "32-sensor-history")
            ogcApp.buttons["nav_back"].tap()
        } else {
            ogcWait(ogcApp.buttons["sensor_record"], 5, "记录页按钮缺失")
            XCTAssertEqual(ogcApp.buttons["sensor_record"].label, "停止记录")
            ogcAttach(ogcApp, "31-sensor-recording")
            ogcApp.buttons["sensor_record"].tap()
            ogcApp.buttons["sensor_history"].tap()
            ogcWait(ogcApp.buttons["nav_back"], 10, "历史记录页未打开")
            ogcAttach(ogcApp, "32-sensor-history")
            ogcApp.buttons["nav_back"].tap()
        }

        ogcApp.buttons["tab_3"].tap()
        ogcWait(ogcApp.staticTexts["weather_address"], 10, "天气地图地址缺失")
        ogcApp.buttons["weather_layer_ogcTemperature"].tap()
        XCTAssertFalse(ogcApp.buttons["subscription_close"].waitForExistence(timeout: 2), "已订阅图层操作被错误拦截")
        ogcApp.buttons["weather_mode_alert"].tap()
        let ogcAlertsClose = ogcApp.buttons["weather_alerts_close"]
        if ogcAlertsClose.waitForExistence(timeout: 10) {
            ogcAttach(ogcApp, "33-weather-alerts")
            ogcAlertsClose.tap()
        } else {
            XCTAssertFalse(ogcApp.buttons["subscription_close"].exists, "已订阅预警操作被错误拦截")
        }

        ogcApp.buttons["tab_0"].tap()
        ogcApp.buttons["compass_settings"].tap()
        ogcWait(ogcApp.buttons["settings_membership"], 10, "设置页未出现")
        ogcApp.buttons["settings_membership"].tap()
        let ogcClose = ogcApp.buttons["subscription_close"]
        ogcWait(ogcClose, 10, "会员中心未全屏展示订阅页")
        let ogcSubscribe = ogcApp.buttons["subscription_subscribe"]
        let ogcRestore = ogcApp.buttons["subscription_restore"]
        let ogcTerms = ogcApp.buttons["subscription_terms"]
        let ogcPrivacy = ogcApp.buttons["subscription_privacy"]
        let ogcPlanButtons = ogcApp.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "plan_"))
        XCTAssertGreaterThanOrEqual(ogcPlanButtons.count, 2, "订阅页应展示可购买方案")
        XCTAssertTrue(ogcApp.staticTexts["subscription_trial"].exists, "订阅页缺少试用说明")
        XCTAssertTrue(ogcApp.staticTexts["subscription_disclaimer"].exists, "订阅页缺少续订说明")
        for ogcElement in [ogcSubscribe, ogcRestore, ogcTerms, ogcPrivacy] {
            XCTAssertTrue(ogcElement.exists, "订阅页缺少必需入口")
            XCTAssertTrue(ogcElement.isHittable, "订阅页入口不可点击")
        }
        let ogcScreen = ogcApp.windows.firstMatch.frame
        for ogcElement in [ogcClose, ogcSubscribe, ogcRestore, ogcTerms, ogcPrivacy] {
            XCTAssertTrue(
                ogcScreen.contains(ogcElement.frame),
                "订阅页元素超出屏幕：\(ogcElement.identifier)"
            )
        }
        ogcAttach(ogcApp, "34-subscription-fullscreen")
        ogcClose.tap()
        ogcWait(ogcApp.buttons["settings_membership"], 10, "关闭订阅页后未回到设置页")
        ogcApp.buttons["nav_back"].tap()
    }

    func testRejectUsageTerminatesApp() {
        let ogcApp = ogcLaunch(ogcReset: true, ogcEntitled: false)
        ogcFinishOnboarding(ogcApp, ogcDismissSubscription: true)
        let ogcReject = ogcApp.buttons["残忍拒绝"]
        ogcWait(ogcReject, 10, "使用须知缺少拒绝按钮")
        ogcReject.tap()
        XCTAssertTrue(ogcApp.wait(for: .notRunning, timeout: 10), "拒绝后应用应立即退出")
        ogcApp.launchArguments = ["-ogcUITestReset"]
        ogcApp.launch()
        ogcWait(ogcApp.buttons["onboarding_continue"], 20, "拒绝后重新打开应回到首次流程")
    }
}
