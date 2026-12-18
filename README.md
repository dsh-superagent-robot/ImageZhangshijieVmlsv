# 户外指南针（ImageZhangshijieVmlsv）

原生 iOS 户外工具应用，固定 Bundle ID 为 `com.tracking.altitude.lunar`，最低支持 iOS 16.0，仅 iPhone（`TARGETED_DEVICE_FAMILY = "1"`）。

## 功能

- 开屏动画、首次使用须知、3 页首次引导（2 页功能引导 + 第 3 页订阅引导）
- 底部五页签：指南针、水平仪、计时器（气压/海拔记录）、天气地图、水印相机
- 指南针方位/经纬度/海拔/气压、水平仪姿态气泡、气压与海拔曲线、历史记录
- 天气地图定位、地址反查、图层切换、天气预警列表
- 水印样式列表、取景、水印拖动、拍照/相册成片预览与相册保存
- 设置页、用户协议/隐私政策网页、评分浮层
- StoreKit 2 订阅、恢复购买、受限功能拦截与一次性续接

## 架构

按仓库根目录《架构方案.md》的 PlanK MVI 页面状态机实现：

```text
Sources/
├── ApplicationRoot/  入口与组合根
├── BusinessModels/   记录、快照、修改、校验、Repo/Feature 协议
├── Intents/          页面阶段
├── Transitions/      纯迁移
├── Effects/          Feature actor 与天气读取
├── Persistence/      带版本原子存储、偏好、订阅状态
├── Networking/       可注入远端读取
├── Presentation/     SwiftUI 页面、导航、订阅与引导
├── Support/          定位、运动、气压、相机、相册、网络、日志
└── Resources/        Info.plist、Assets、Localizable.xcstrings、GIF、协议
```

## 构建

```bash
xcodegen generate
xcodebuild -project ImageZhangshijieVmlsv.xcodeproj \
  -scheme ImageZhangshijieVmlsv \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  -derivedDataPath ./DerivedData build
```

构建产物位于 `./DerivedData`（已在 `.gitignore` 中忽略）；验证日志、截图和交付证据提交到 `Verification/`。

## 测试

```bash
xcodebuild test -project ImageZhangshijieVmlsv.xcodeproj \
  -scheme ImageZhangshijieVmlsv \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  -derivedDataPath ./DerivedData
```

UI 测试覆盖首次引导、使用须知、页签切换、受限入口订阅拦截与关闭不续接、设置/协议、订阅页一屏布局、天气预警、水印取景、历史记录行与左滑删除等流程。真机传感器、真实相机与真实商店购买/恢复需在真机与商店账号环境验证。

## 数据与外部服务

- 气压/海拔历史记录保存在应用支持目录的 `sensor_records.json`，带版本信封，停录时原子写入。
- 隐私政策地址来自 `项目信息.json` 的 `app.privacy_url`；用户协议无外部地址，使用随包 `UserAgreement.html`。
- 天气预警与降水雷达使用需求文档列出的公开端点；其余图层数据路径未由项目方指定，路径留空时界面显示空态，不伪造数据。图层数据端点可在 `Info.plist` 的 `OGCWeatherLayer*URL` 中配置。
- 未接入任何账号登录、第三方统计/广告 SDK 或 App Extension。
