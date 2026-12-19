#!/bin/bash
# Builds the balance lab against Core and runs it. See Tools/Lab.swift for the options.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check
# Rebuilt whenever the sources differ from the ones the binary was built from, by content: a file
# restored with an old date or deleted must never leave a stale lab behind.
stamp=$(cat Core/*.swift Tools/Lab.swift | shasum | cut -d' ' -f1)
if [ ! -x .build/check/Lab ] || [ "$(cat .build/check/Lab.stamp 2>/dev/null)" != "$stamp" ]; then
    swiftc -module-cache-path .build/check/modules -O Core/*.swift Tools/Lab.swift -o .build/check/Lab
    echo "$stamp" > .build/check/Lab.stamp
fi
exec .build/check/Lab "$@"
