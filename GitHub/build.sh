#!/bin/zsh
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=15.0
stage=$(mktemp -d /private/tmp/glide.XXXXXX)
app="$stage/Glide.app/Contents"
mkdir -p build/cache "$app/MacOS" "$app/Resources"
cp -X Info.plist "$app/"
swiftc -module-cache-path build/cache Icon.swift -o build/icon
build/icon "$app/Resources/Glide.icns"
clang -fobjc-arc -O2 -c Sources/Hardware.m -o build/hardware.o
swiftc -module-cache-path build/cache -swift-version 5 -import-objc-header Sources/Hardware.h Sources/*.swift build/hardware.o -framework CoreAudio -framework AudioToolbox -o "$app/MacOS/Glide"
codesign --force --sign - "$stage/Glide.app"
codesign --verify --strict "$stage/Glide.app"
echo "$stage" > build/path
ditto -c -k --keepParent --norsrc "$stage/Glide.app" Glide.zip
echo "Glide.zip"
