# This is what you need to do next

Written 2026-12-10, after the kit and vending playtest fixes (Draft 22) and bits as prismatic pixels (Draft 23). Branch `stage/03-loot`. Nothing is on `main` beyond the first half of Stage 3.

## 1. Set up on the other PC

```powershell
git fetch origin
git switch stage/03-loot
git pull
git config core.hooksPath .githooks          # if not done on this clone
# GDScript Formatter 0.28.0 at .tools/gdscript-formatter.exe (gitignored)
$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path godot --import   # look for ERROR / SCRIPT ERROR lines
```

Builds are gitignored, so make the playtest build on that PC:

```powershell
& $env:GODOT_BIN --headless --path godot --export-release Windows ../build/windows/Game.exe
```

Optional sanity check (from `godot/`): `.\addons\gdUnit4\runtest.cmd -a res://tests/unit -a res://tests/e2e --ignoreHeadlessMode --headless` should report 859 test cases, 0 failures.

## 2. Things to look at in the build

- **Ammo cap:** you start full at 350 and can't carry more. At the cap, ammo boxes stay on the ground and the ammo machine refuses (deny click). Both numbers are in `godot/data/player.json`.
- **HAUL** on the HUD is now the value of carried items only; BITS is the bits.
- **Bits are pixels:** one pastel pixel per bit, fixed colours with an occasional white twinkle. Check they read at your screen size, that piles don't get confused with your shots or enemy fire, and whether the spread (`grain_speed_scale` 1.3 in `godot/data/loot_rules.json`) feels right.

## 3. Step 10: close Stage 3

From the plan (`docs/plans/stage-03-plan.html`):

- Run end panel and dev run log finished.
- Art bible, audio bible, manifest and README credits checked against each other.
- All perf probes (they need the throttled profile and an untouched PC: `..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf`) and the screenshot suite.
- The stage playtest build.

**Stage 3 exit** (`docs/build-order.md`): looting-while-fighting playtested; tests that bits drop from every source and death loses everything carried; ground loot perf probe within budget. Then you sign off, Claude merges `stage/03-loot` to `main` (merge commit), tags `stage-03`, and Stage 3b (the pod screen) starts.

## Where things are

- Plans: `docs/plans/stage-03-plan.html` (whole stage), `stage-03-kit-plan.html`, `stage-03-vending-plan.html`, `stage-03-bit-pixels-plan.html`
- Design: `docs/DESIGN.md` Draft 23; history in `docs/changelog.md`
- Perf notes: `docs/performance.md` (the laptop's raid probes can miss by a few percent depending on its thermal state)
