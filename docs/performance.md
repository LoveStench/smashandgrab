# Performance

## Targets
- Reference PC: RTX 3060 class, 6-8 core CPU, 16 GB RAM, 1440p60.
- Raid: 300 active enemies at 60fps (16.6 ms frame) with both flow fields. Confirm in the Stage 1 perf spike.
- Entry: bullet budget set in the entry perf spike (Stage 6).
- Loot: ground loot cap set in the loot perf probe (Stage 3).

## Throttled profile
The dev PC is faster than the reference, so performance is judged on a throttled profile run through `tools/throttle.ps1`. [OPEN: to be written in Stage 1 with the first perf probe. Planned approach: pin Godot to a subset of cores with lower process priority, lock the frame cap off, and report frame time percentiles rather than average fps.]

## Probes
Perf probes live in `godot/tests/perf/`. Each probe prints `PERF <name> <metric>=<value> budget=<value>` lines and fails if over budget.

| Probe | Stage | Budget | Last result |
|---|---|---|---|
| (none yet) | | | |

## Rendering notes
- Game renders at 960x540 into one SubViewport, then one full-screen shader pass upscales it. The upscale costs one textured quad per frame at any resolution.
- Renderer is Compatibility (OpenGL) [PROPOSED]; revisit if probes say so.
