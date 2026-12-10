# This is what you need to do next

Written 2026-12-10, after Stage 3 step 10 (close, Draft 24). Branch `stage/03-loot`. Nothing is on `main` beyond the first half of Stage 3. Stage 3 is built; what's left is the stage playtest and your sign-off.

## 1. Set up on the other PC

```powershell
git fetch origin
git switch stage/03-loot
git pull
git config core.hooksPath .githooks          # if not done on this clone
# GDScript Formatter 0.28.0 at .tools/gdscript-formatter.exe (gitignored)
$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path godot --import   # look for ERROR / SCRIPT ERROR lines
& $env:GODOT_BIN --headless --path godot --export-release Windows ../build/windows/Game.exe
```

Sanity check (from `godot/`): `.\addons\gdUnit4\runtest.cmd -a res://tests/unit -a res://tests/e2e --ignoreHeadlessMode --headless` should report 891 test cases, 0 failures.

## 2. Perf probes on an idle PC

The close run was taken with another game running, so every probe read about double and nothing was recorded. Close other games, then from `godot/`:

```powershell
..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf
```

Expected from earlier today: ground_loot sim p95 about 5.6 (budget 6), loot 0.57 (0.8), bit pixels 0.61 (0.8); raid_level 5.3 / 6.6; swarm 5.0 / 6.3; idle 0.27 (0.3). The flow field probe may read 1.5-1.8 against 1.5: known, left for Stage 4 (close plan D3). Then the screenshot suite (`.\addons\gdUnit4\runtest.cmd -a res://tests/screenshots`) and look at `out/screenshots/`.

## 3. The stage playtest

- Fight through the test level and loot as you go: does pick-up feel automatic, and do bits, items and beams read in a full swarm?
- Does pushing threat pay (better loot at higher threat)?
- Ammo cap, stims, grenades and vending in one run: does the run power economy hold together?
- Extract once and die once: is the run end panel clear? It now shows Bits and Items apart, and a red LOST line on death.
- The dev run log (`%APPDATA%\Godot\app_userdata\<project>\run_log.csv`) has a new `loot_lost` column; `loot_value` is 0 on a death. The old file is set aside automatically.

## 4. Sign-off

**Stage 3 exit** (`docs/build-order.md`): looting while fighting playtested; bits drop from every source (`loot_roller_test`, `drops_test`); death loses everything carried (`loot_test`: panel and run log); ground loot probe within budget. When you sign off, Claude merges `stage/03-loot` to `main` (merge commit), tags `stage-03`, and plans Stage 3b (the pod screen).