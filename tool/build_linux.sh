#!/usr/bin/env bash
# 本机构建 Linux x64 发布包（tar.gz），放进 build/dist/；在 tool/build_android.sh 之后运行。
# 需要 clang、cmake、ninja、pkg-config、libgtk-3-dev、libsecret-1-dev。
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -nE 's/^version: *([0-9.]+).*/\1/p' pubspec.yaml)
python3 tool/l10n.py
flutter build linux --release
mkdir -p build/dist
rm -rf build/linux-pkg && mkdir -p build/linux-pkg
cp -r build/linux/x64/release/bundle build/linux-pkg/komari
tar -C build/linux-pkg -czf "build/dist/Komari-$version-linux-x64.tar.gz" komari
(cd build/dist && sha256sum Komari-* > SHA256SUMS.txt)
ls -la build/dist
