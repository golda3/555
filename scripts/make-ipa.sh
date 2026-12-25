#!/usr/bin/env bash
#
# 打一个未签名的 ipa（用于 Sideloadly / AltStore 自签安装）
#
#   bash scripts/make-ipa.sh                # 带 NFC 权限（需要付费开发者账号才能签得上去）
#   bash scripts/make-ipa.sh --strip-nfc    # 去掉 NFC 权限，免费 Apple ID 也能签
#
# 需要 macOS + Xcode 15 以上。在 GitHub Actions 的 macos runner 上会自动跑。
#
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

APP_NAME="ElevatorCardAssistant"
STRIP_NFC=0
[ "${1:-}" = "--strip-nfc" ] && STRIP_NFC=1

if [ "$STRIP_NFC" = "1" ]; then
  echo "==> 模式：去掉 NFC entitlement（免费 Apple ID 自签用）"
  cat > "$APP_NAME/$APP_NAME.entitlements" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict/>
</plist>
PLIST
else
  echo "==> 模式：保留 NFC entitlement（运行时能用 Core NFC 读卡）"
fi

echo "==> 清理旧产物"
rm -rf build dist "$APP_NAME-unsigned.ipa"

echo "==> xcodebuild"
xcodebuild \
  -project "$APP_NAME.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP_PATH="build/Build/Products/Release-iphoneos/$APP_NAME.app"
if [ ! -d "$APP_PATH" ]; then
  echo "!! 构建失败：找不到 $APP_PATH" >&2
  exit 1
fi

echo "==> 打包 ipa"
mkdir -p dist/Payload
cp -R "$APP_PATH" dist/Payload/
( cd dist && zip -qry "../$APP_NAME-unsigned.ipa" Payload )
rm -rf dist

echo "==> 完成"
ls -lh "$APP_NAME-unsigned.ipa"
echo "把这个文件拷到 Windows，用 Sideloadly 拖进去签名安装即可。"