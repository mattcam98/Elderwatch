# Overhaul progress (Dec 2026)

Log for the pass based on the Bloons TD design study. Update it after each step.

## Toolchain (Linux server)

- Swift 6.0.3 at `/opt/swift/usr/bin` (`export PATH=/opt/swift/usr/bin:$PATH`). `Tools/check.sh` builds and runs `Core/` and `Tests/` here in about 2.5 minutes.
- Blender 4.2 at `/opt/blender/blender` (headless, Cycles on CPU). ImageMagick, FFmpeg, NumPy, SciPy and Polars installed system-wide.
- `Game/` (SpriteKit, SwiftUI, AVFoundation) and `UITests/` can't be compiled on Linux. They were reviewed by reading and parse cleanly. `Game.swift` and `Soundscape.swift` also type-check against small stand-ins for Apple's frameworks.
- `SOFT=1 .build/check/Balance` prints every failed balance target instead of stopping at the first.

## Decisions

- **Longer roads**: 4–8 waves became 8–14 (`8 + land + 2·tier`); delves are 12 with a mid-boss on wave 6. Reason: the study's two clocks. Rank 3 used to arrive on wave 3 of 4. Now every path reaches it by wave 3–4 and fights for 75–85% of the run's combat.
- **Formations**: each wave has a named, intended problem with its own spacing, and the preview names it.
- **Siege Ram** (the study's carrier): slow, arrow-resistant, ignores stuns and pushback, cracks at half health (texture, sound, popup) and splits into four wolves. Appears from the second Night watch.
- **Health curve**: `1 + 0.10·w + 0.013·w²` (0.008 on the first road). Concussion stun 0.5 → 0.35 s. No build may win every fresh mission.
- **Defeat diagnosis**: the battle records its costliest breach and names a hypothesis.
- **Training yard** (the study's sandbox): endless vigil, 50,000 gold, no lost hearts, no rewards, open after Thornvale.
- **Commitment warning**: rank 2 previews name the path they cap.
- **Audio**: `crack` (shell breaks) and `rumble` (heavy arrival) cues; warnings duck the music for 1.4 s.
- **Tower art kept painted.** A Blender tower kit was prototyped for the Archer family. At sprite size it read thinner and plainer than the painted bodies, and the existing overlays are already specific to each family and path. The prototype was deleted. The kit is kept for the ram.
- **Maps unchanged**: the best spot covers 2.4–4.4× the lane of the median spot on every road.
- **Rendering unchanged**: sprites, glow textures and batching are already in place. Lightning shape nodes are short-lived (about three alive at a time). Device profiling is needed before changing anything.

## Second pass

- Fixed endless waves: pushback plus slows plus healing could hold foes forever (36 of 1,920 random runs, now 0).
- Raised the weaker path of Archer, Storm, Dawn and Thorn. Numbers and method are in [Balance](Balance.md).
- Roads 1–4 no longer repeat a formation back to back.
- Locked Thorn, Ballista and Belfry now name the road that unlocks them. They all said Cinder Abbey.
- Ram arrivals rumble in the training yard.
- The balance suite plays 120 seeded random battles and fails on any wave that never ends.

## Done

- [x] Toolchain; baseline green.
- [x] Formations, longer roads, Siege Ram, tuned curve, parallel balance sweep, dominance check.
- [x] RunPacing two clocks; Rules updated and extended (determinism byte-for-byte, ram, crack, diagnosis, yard, commitment).
- [x] Game: ram rendering and crack, delve lord fix, delve text, staged ram in `-showcase`, diagnosis on defeat, cues and ducking, yard in Atlas and header, field guide lines.
- [x] UITests: Thornvale played over 8 waves with upgrades; wave labels updated.
- [x] Blender kit and ram renderer; `Tools/pbx.py`; Bench.
- [x] Docs: README, Progression, Balance, Verification, Tools/Blender/README.
- [x] Independent review of the Game/UITests diff (no blockers; minor fixes applied).

## Open (needs Apple hardware or people)

See [Verification](Verification.md#formations-siege-ram-and-training-yard--17-december-2026): build and UI tests on macOS, ram readability in motion, audio levels, device FPS, thermals and battery, human playtests of run length and the first Shade wave.
