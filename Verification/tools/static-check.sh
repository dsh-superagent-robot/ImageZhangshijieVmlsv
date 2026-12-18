#!/bin/bash
# 可重跑的静态核验：只读取工程、源码、快照和构建产物，不修改业务数据。
set -uo pipefail
cd "$(dirname "$0")/../.."
OUT="Verification/logs/static-checks.log"
APP="DerivedData/Build/Products/Debug-iphonesimulator/ImageZhangshijieVmlsv.app"
mkdir -p Verification/logs
{
  echo "===== 文件指纹 ====="
  shasum -a 256 架构方案.md AGENTS.md 需求文档.md 项目信息.json API文档/快照清单.json
  echo
  echo "===== project.yml 关键值 ====="
  grep -nE "SWIFT_VERSION|SWIFT_STRICT_CONCURRENCY|TARGETED_DEVICE_FAMILY|PRODUCT_BUNDLE_IDENTIFIER|INFOPLIST_FILE|GENERATE_INFOPLIST_FILE" project.yml
  echo
  echo "===== 禁止通用禁签设置检查（无输出表示通过）====="
  grep -RnE "CODE_SIGNING_ALLOWED|CODE_SIGNING_REQUIRED|DEVELOPMENT_TEAM|PROVISIONING_PROFILE" project.yml Sources 2>/dev/null | grep -vE "\.xcodeproj|\.xcworkspace" || true
  echo
  echo "===== 账号/登录/GPT 入口扫描（无输出表示通过）====="
  grep -RnE "登录|注册|退出登录|Login|Sign in|GPT|openai" Sources 2>/dev/null | grep -vE "UserAgreement|Localizable" || true
  echo
  echo "===== App Extension 源码/配置扫描（无输出表示未创建扩展）====="
  grep -Rn "NSExtension\|appex\|ScreenTranslationBroadcast\|translateKeyboard" project.yml Sources 2>/dev/null || true
  find "$APP" -name "*.appex" -print 2>/dev/null
  if [ -d "$APP/PlugIns" ]; then echo "PlugIns exists"; ls -la "$APP/PlugIns"; else echo "PlugIns: none"; fi
  echo
  echo "===== 构建产物 Info.plist ====="
  plutil -p "$APP/Info.plist" | grep -E "CFBundleIdentifier|CFBundleDisplayName|UIDeviceFamily|CFBundleShortVersionString|CFBundleVersion|NSLocation|NSMotion|NSCamera|NSPhotoLibrary|NSAppTransportSecurity"
  echo
  echo "===== UIDeviceFamily ====="
  plutil -extract UIDeviceFamily json -o - "$APP/Info.plist"
  echo
  echo "===== 构建设置（关键项）====="
  xcodebuild -project ImageZhangshijieVmlsv.xcodeproj -scheme ImageZhangshijieVmlsv -configuration Debug -showBuildSettings 2>/dev/null \
    | grep -E "TARGETED_DEVICE_FAMILY|SWIFT_VERSION|SWIFT_STRICT_CONCURRENCY|CODE_SIGNING_ALLOWED|CODE_SIGNING_REQUIRED|PRODUCT_BUNDLE_IDENTIFIER|IPHONEOS_DEPLOYMENT_TARGET"
  echo
  echo "===== 本机化键与资源 ====="
  find "$APP" -maxdepth 1 \( -name "*.gif" -o -name "*.html" -o -name "*.car" \) -print | sort
  ls "$APP/zh-Hans.lproj" 2>/dev/null
  echo
  echo "===== 扩展验证脚本 ====="
  python3 Verification/verify-app-extensions.py --app "$APP" --output Verification/app-extension-validation.json
} > "$OUT" 2>&1
cat "$OUT"
