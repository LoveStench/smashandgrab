# This is what you need to do next

Written 2026-12-10, at the end of Stage 3 step 9 (vending machines). Branch `stage/03-loot`, last commit before this note `ac4e16c`. Everything is committed and pushed; nothing is on `main` beyond the first half of Stage 3.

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
cd godot
& $env:GODOT_BIN --headless --path . --export-release Windows ../build/windows/Game.exe
```

Optional sanity check (from `godot/`): `.\addons\gdUnit4\runtest.cmd -a res://tests/unit -a res://tests/e2e --ignoreHeadlessMode --headless` should report 810 test cases, 0 failures.

## 2. Playtest (one session covers steps 8 and 9)

Run `build/windows/Game.exe` and play the test level a few times. Things to try:

- **Finite ammo:** you start with 450 rounds. Running dry switches to the revolver; an ammo box switches back.
- **Stims (Q):** heal 40 over 1 s. Refused (deny click) at full health, while one is healing, or with none.
- **Grenades (G):** land at the cursor (max 224 px), burst after 1 s, 72 px radius, 120 to enemies, **30 to you**, and break crates.
- **Vending machines (E):** ammo in the dock by the start, stims in the hall beside the first bulkhead, grenades in the south-west room by pod B. Ammo box 20 bits, stim 40, grenade 40. Hold E to keep buying. Short of bits or at the cap of 5 gives the deny click.
- Start kit is 2 stims and 2 grenades.

Questions to answer:

1. Does ammo run out too soon, too late or about right? The dev run log (`ammo_spent`, `ammo_found`, `ammo_left`, `bits_spent` columns) records each run, so a few runs give real numbers.
2. Are the prices right? Did you buy things, and did it feel like a real choice against what you take home?
3. Is the grenade's self-damage (30) fair, and is the throw readable?
4. Are the machines easy to spot and read (price, E prompt, the amber "can't afford" state)?
5. Anything else that felt off.

## 3. Then tell Claude

Paste your notes and say "playtest notes for kit and vending". Claude fixes what comes out of them first, then does step 10.

## 4. Step 10: close Stage 3

From the plan (`docs/plans/stage-03-plan.html`):

- Run end panel and dev run log finished.
- Art bible, audio bible, manifest and README credits checked against each other.
- All perf probes (they need the throttled profile and an untouched PC: `..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf`) and the screenshot suite.
- The stage playtest build.

**Stage 3 exit** (`docs/build-order.md`): looting-while-fighting playtested; tests that bits drop from every source and death loses everything carried; ground loot perf probe within budget. Then you sign off, Claude merges `stage/03-loot` to `main` (merge commit), tags `stage-03`, and Stage 3b (the pod screen) starts.

## Where things are

- Plans: `docs/plans/stage-03-plan.html` (whole stage), `stage-03-kit-plan.html`, `stage-03-vending-plan.html`
- Design: `docs/DESIGN.md` Draft 21; history in `docs/changelog.md`
- Perf notes: `docs/performance.md` (the laptop's raid probes can miss by a few percent depending on its thermal state)
