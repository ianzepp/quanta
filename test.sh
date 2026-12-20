#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
work=$(mktemp -d .build/test.XXXXXX)
cp Generated/*.metal "$work/"
for tool in Checks Smoke; do
  xcrun swiftc -O -parse-as-library -target arm64-apple-macosx15.0 Sources/{Model,Engine}.swift "Tools/$tool.swift" -o "$work/$tool"
done
"$work/Checks"
if [[ $# -gt 0 ]]; then
  src=$1
else
  src="$work/sample.safetensors"
  python3 Tools/sample.py "$src"
fi
mkdir "$work/output"
"$work/Smoke" "$src" "$work/output"
python3 Tools/verify.py "$src" "$work/output/"*.safetensors
