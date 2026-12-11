# This is what you need to do next

Written 2026-12-10. Two branches are waiting on you:

- `stage/03-loot`: Stage 3 is closed out (step 10, Draft 24). It needs a fair perf probe run, the stage playtest and your sign-off.
- `stage/03b-pod-screen`: Stage 3b (the pod screen) is built on top of it (Drafts 25 and 26). Its full test run, screenshots and probes haven't been run yet (you were gaming).

## 1. Set up

```powershell
git fetch origin
git switch stage/03b-pod-screen     # has everything from stage/03-loot too
git pull
git config core.hooksPath .githooks          # if not done on this clone
$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path godot --import   # look for ERROR / SCRIPT ERROR lines
```

## 2. Run everything (PC idle, games closed)

From `godot/`:

```powershell
.\addons\gdUnit4\runtest.cmd -a res://tests/unit -a res://tests/e2e --ignoreHeadlessMode --headless
..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf
.\addons\gdUnit4\runtest.cmd -a res://tests/screenshots
```

- Unit and e2e: 891 on `stage/03-loot`; 3b adds 58 (pod rules 18, pod sort 17, grid 6, run summary 1, run log 1, pod screen e2e 15), so about 949. The new 3b files and every suite they touch passed headless as they were written.
- Perf (from earlier today on an idle PC): ground_loot sim p95 about 5.6 (budget 6), loot 0.57 (0.8), bit pixels 0.61 (0.8); raid_level 5.3 / 6.6; swarm 5.0 / 6.3; idle 0.27 (0.3). The flow field probe may read 1.5-1.8 against 1.5: known, left for Stage 4. The pod screen is a separate UI and doesn't touch the raid's per-frame path.
- Screenshots: new `pod_screen_1080p.png`, `pod_screen_1440p.png`, `pod_screen_confirm_1080p.png`, `pod_screen_stash_full_1080p.png` in `out/screenshots/`. Look at each for clipping and overlap (the pod screen layout hasn't been seen rendered yet).
- Then the build: `& $env:GODOT_BIN --headless --path godot --export-release Windows ../build/windows/Game.exe`.

## 3. Playtest

Stage 3 (looting while fighting):
- Fight through the test level and loot as you go: does pick-up feel automatic, and do bits, items and beams read in a full swarm?
- Does pushing threat pay (better loot at higher threat)?
- Ammo cap, stims, grenades and vending in one run: does the run power economy hold together?
- Die once: the run end panel shows a red LOST line.

Stage 3b (the pod screen):
- Extract, press E on the run end panel, sort the haul: click to pick several, drag to pick a group, Shift+click to send one, Ctrl+A, Esc. R recycles (with a confirm), Enter launches.
- Raid a few times: the stash fills (60 slots), and its free space starts to cap what you keep. F7 empties it. F6 in a raid adds the flight recorder quest item: it can't be recycled and always goes home.
- Pod 12, stash 60 and the recycle rate are in `godot/data/pod.json` (F3, Pod tab).
- The dev run log (`run_log.csv`) gains `kept_slots` and `recycled_bits`.

## 4. Sign-off and merges

Stage 3 first: Claude merges `stage/03-loot` into `main` (merge commit) and tags `stage-03`. Then Stage 3b: `stage/03b-pod-screen` into `main`, tag `stage-03b`. After that, Stage 4 (procgen).