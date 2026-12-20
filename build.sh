#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=dist/Quanta.app
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res" .build
cp Info.plist "$app/Contents/"
cp Runtime/{server,mlx_backend}.py "$res/"
cp Generated/*.metal Generated/GRADUS-LICENSE-MIT.txt "$res/"
python3 Tools/sample.py "$res/Sample.safetensors"
xcrun swift Tools/Icon.swift .build/Quanta.iconset
iconutil -c icns .build/Quanta.iconset -o "$res/Quanta.icns"
xcrun swiftc -O -target arm64-apple-macosx15.0 -parse-as-library Sources/*.swift -o "$app/Contents/MacOS/Quanta"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
