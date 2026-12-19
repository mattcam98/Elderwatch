#!/bin/bash
# Builds the balance lab against Core and runs it. See Tools/Lab.swift for the options.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check
if [ ! -x .build/check/Lab ] || [ -n "$(find Core Tools/Lab.swift -newer .build/check/Lab -name '*.swift')" ]; then
    swiftc -module-cache-path .build/check/modules -O Core/*.swift Tools/Lab.swift -o .build/check/Lab
fi
exec .build/check/Lab "$@"
