#!/bin/bash
# XcodeGen 없이 swiftc + actool로 MacSweep.app을 빌드해 ~/Applications에 설치한다.
# 사용법: scripts/build.sh
set -euo pipefail
cd "$(dirname "$0")/.."

BUILD=build
APP="$BUILD/MacSweep.app"
DEST="$HOME/Applications/MacSweep.app"
SDK=$(xcrun --show-sdk-path --sdk macosx)

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "▶ Swift 컴파일"
xcrun swiftc -swift-version 6 -target arm64-apple-macos14.0 -sdk "$SDK" -O -parse-as-library \
  $(find Sources -name '*.swift') -o "$APP/Contents/MacOS/MacSweep"

echo "▶ 에셋(아이콘) 컴파일"
xcrun actool Sources/Assets.xcassets --compile "$APP/Contents/Resources" \
  --platform macosx --minimum-deployment-target 14.0 --app-icon AppIcon \
  --output-partial-info-plist "$BUILD/assets-partial.plist" >/dev/null

echo "▶ Info.plist"
sed -e 's/$(PRODUCT_BUNDLE_IDENTIFIER)/com.yourname.MacSweep/' \
    -e 's/$(EXECUTABLE_NAME)/MacSweep/' Sources/Info.plist > "$APP/Contents/Info.plist"

echo "▶ 서명 (ad-hoc)"
codesign --force -s - --entitlements Sources/MacSweep.entitlements "$APP"

echo "▶ 설치: $DEST"
pkill -f "MacSweep.app/Contents/MacOS/MacSweep" || true
mkdir -p "$HOME/Applications"
rm -rf "$DEST"
ditto "$APP" "$DEST"
touch "$DEST"   # Finder/Dock 아이콘 캐시 갱신
echo "✓ 완료"
