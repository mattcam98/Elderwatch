# Overhaul progress (Dec 2026)

Persistent log for the Bloons-TD-study pass. Update after each step.

## Toolchain (Linux server)

- Swift 6.0.3 at `/opt/swift/usr/bin` (`export PATH=/opt/swift/usr/bin:$PATH`). `Tools/check.sh` builds and runs `Core/` + `Tests/` here.
- Blender 4.2 at `/opt/blender/blender` (headless, `-b`).
- ImageMagick, FFmpeg, NumPy, SciPy, Polars installed system-wide.
- `Game/` (SpriteKit, SwiftUI) and `UITests/` cannot be compiled on Linux. Every change there needs a macOS build.

## Decisions

- Missions lengthen from 4–8 waves to 8–14 (`8 + land + 2·tier`), delves 12 with a mid-boss on 6. Reason: the study's "two clocks". Rank 3 used to land on wave 3 of 4 with ~80 s left; now it lands by wave 3 and fights for most of the run.
- Each wave has a named formation (the intended problem): file, rush, packs, column, veil, sky, escort, carrier, boss. Spacing differs per formation (tight packs 0.16 s inside, 2.6 s between). The preview text names the problem.
- New foe: Siege Ram (carrier). Slow, arrow-resistant, ignores stuns and pushback, splits into four wolves where it dies. From the first Night watch.
- Health: `1 + 0.10·w + 0.013·w²` (0.008 on the first road), w = wave − 1. Tuned with the parallel balance sweep, all route targets met.
- Balance sweep runs in parallel (`DispatchQueue.concurrentPerform`), 28 s on 36 cores. `SOFT=1` prints all failures instead of stopping.

## Done

- [x] Toolchain installed, baseline `Tools/check.sh` green before changes.
- [x] Formations, longer missions, Siege Ram in Core.
- [x] Rules tests updated (delve length, formation order, ram gating).

## In progress / next

- [ ] RunPacing: two-clock check (rank 3 within 60% of waves, ≥50% of combat after).
- [ ] Game: Field ram art + fracture, delve lord check (`wave == 7` → `mission.waves`), field guide text, staged demos.
- [ ] Leak report (which foe, lane, health) on defeat.
- [ ] Determinism test: save/restore mid-wave continues identically.
- [ ] Blender pipeline: ram sprite; evaluate tower rank sheets.
- [ ] Docs: README, Balance.md, Verification.md.
- [ ] Final audit and independent review.
