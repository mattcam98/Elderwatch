#!/bin/bash
# Renders the three maps to the folder given (default Docs/Preview/Maps). Add --grid for build spots.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-Docs/Preview/Maps}"
mkdir -p "$out" .build/check
swiftc -module-cache-path .build/check/modules -O Core/*.swift Game/Painter.swift Tools/MapPreview.swift -o .build/check/MapPreview
.build/check/MapPreview "$out" "${@:2}"
