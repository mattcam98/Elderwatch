#!/bin/sh
# Proves a change left existing modes alone: the same scripted battles, played on the rules of a
# commit (default HEAD) and on the working copy, must end in the same state to the bit.
# Usage: Tools/same.sh [commit] [ticks per battle, default 40000]
set -e
cd "$(dirname "$0")/.."
ref=${1:-HEAD}
ticks=${2:-40000}
out=.build/same
rm -rf "$out"
mkdir -p "$out/old"
for f in $(git ls-tree --name-only "$ref" Core/ | grep '\.swift$'); do
  git show "$ref:$f" > "$out/old/$(basename "$f")"
done
swiftc -O -module-cache-path .build/check/modules "$out"/old/*.swift Tools/Same.swift -o "$out/before"
swiftc -O -module-cache-path .build/check/modules Core/*.swift Tools/Same.swift -o "$out/after"
"$out/before" "$ticks" > "$out/old.txt" &
"$out/after" "$ticks" > "$out/new.txt"
wait
if diff "$out/old.txt" "$out/new.txt" > "$out/diff.txt"; then
  echo "Same: $(wc -l < "$out/new.txt" | tr -d ' ') battles end identically on $ref and the working copy"
else
  cat "$out/diff.txt"
  echo "Same: $(grep -c '^>' "$out/diff.txt") battles differ from $ref"
  exit 1
fi
