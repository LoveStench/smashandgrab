# This is what you need to do next

Written 2026-12-11 (evening). Stages 0 to 4 are merged (tags `stage-00` to `stage-04`). Stage 5 (the mothership) is in progress on `stage/05-mothership`: steps 1 to 4 of 7 are built and pushed. Step 5 (the mothership screen with the loadout and launch tab) needs its plan next.

## What's new since your last playtest

- Fixes from your notes and screenshots: the pause menu now answers Esc, Enter and clicks; enemies no longer end up standing in gaps; patrolling packs walk round walls instead of pinning themselves against them.
- Step 4, the title screen: the game opens on three save slots. Saving is live from here on. Your playthroughs are kept in `user://saves` (in `%APPDATA%\Godot\app_userdata\` under the project's name), and closing the game mid-raid loses the run: the next CONTINUE shows "Last run lost". Delete a slot on the title to start fresh.
- LICENCES on the title lists every credit (none third-party yet), the in-house count and the Godot licence.

## 1. Set up

```powershell
git fetch origin
git switch stage/05-mothership
git pull
$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path godot --import   # look for ERROR / SCRIPT ERROR lines
```

## 2. Run everything (PC idle, editor and games closed)

From `godot/`:

```powershell
.\addons\gdUnit4\runtest.cmd -a res://tests/unit -a res://tests/e2e --ignoreHeadlessMode --headless
..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf
.\addons\gdUnit4\runtest.cmd -a res://tests/screenshots
```

- Unit and e2e: 1419/1419 on 2026-12-11.
- Screenshots: 26/26, all looked at (new: `title_*`, `licences_*`, `pause_*`).
- Perf: every probe passed earlier today. On the step 4 close run the **ground loot probe's p95 spiked** (game CPU 7.8-9.6 against 8.0; its average is unchanged at 5.8), while your Godot editor was open. Turning today's mover change off made no difference, so this looks like noise from the busy PC rather than a regression. Please rerun the probes with the editor closed. If it still fails, tell me and I'll look into it; I haven't loosened any budget.
- The Windows export builds and opens on the title with no errors.

## 3. Playtest (step 4 and the fixes)

- Title: NEW GAME in an empty slot, play a run, extract, LAUNCH on the pod screen, press Esc on the hulk picker to go back to the title, then CONTINUE. Are your gun, stash and bits all there?
- Start a raid, then close the game window. Reopen it and CONTINUE: you should see "Last run lost" naming your gun, and the gun should be gone.
- DELETE: the dialog names what goes and starts on CANCEL. A stray Enter should be safe.
- Pause (Esc in a raid): RESUME and QUIT both work, by key and by mouse.
- Shotgun and grenade enemies near gaps: none should end up standing in a gap.
- Packs: watch one patrol between rooms. It should follow the doorways.
