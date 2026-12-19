#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check
for suite in Rules Recruits Glory March Balance Pacing RunPacing Bench; do
    swiftc -module-cache-path .build/check/modules -O Core/*.swift "Tests/$suite.swift" -o ".build/check/$suite"
    ".build/check/$suite"
done
