#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/bench-test
cp Generated/*.metal .build/bench-test/
xcrun swiftc -O -parse-as-library -target arm64-apple-macosx15.0 Sources/{Model,Engine,Benchmark}.swift Tools/BenchmarkSmoke.swift -o .build/bench-test/Smoke
if [[ $# -eq 1 ]]; then
  "$1" -I Tools/benchmark_fixture.py .build/bench-test
  set -- "$1" .build/bench-test/test-{bf16,f16}/model.safetensors
fi
.build/bench-test/Smoke "$@"
