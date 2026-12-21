#!/usr/bin/env bash
# 本机构建安卓发布包：按 ABI 拆分 + 通用包，输出到 build/dist/。
# 签名读取 KOMARI_KEY_PROPERTIES（默认 ~/.config/komari-app/key.properties），没有时用 debug 签名。
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -nE 's/^version: *([0-9.]+).*/\1/p' pubspec.yaml)
python3 tool/l10n.py
flutter build apk --release --split-per-abi
flutter build apk --release
rm -rf build/dist && mkdir -p build/dist
out=build/app/outputs/flutter-apk
for abi in arm64-v8a armeabi-v7a x86_64; do
  cp "$out/app-$abi-release.apk" "build/dist/Komari-$version-android-$abi.apk"
done
cp "$out/app-release.apk" "build/dist/Komari-$version-android-universal.apk"
(cd build/dist && sha256sum Komari-* > SHA256SUMS.txt)
ls -la build/dist
