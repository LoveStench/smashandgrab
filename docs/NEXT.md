# This is what you need to do next

Written 2026-12-11 (night). Stages 0 to 4 are merged (tags `stage-00` to `stage-04`). **Stage 5 (the mothership) is built** on `stage/05-mothership` and waiting on your second playtest. **Stage 6 (the entry) is built** on `stage/06-entry`, which branches from Stage 5 plus your feedback.

**No tests have been run since the Stage 5 feedback** (you asked to run them after gaming). Both lots are untested: the feedback commit `fe60bc4` and all of Stage 6. Only the import, a script load check and the data lint were run, and all were clean.

## 0. Run the tests (Stage 5 feedback plus Stage 6)

```powershell
git fetch origin
git switch stage/06-entry
$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path godot --import   # look for ERROR / SCRIPT ERROR lines
.\tools\lint.ps1
cd godot
.\addons\gdUnit4\runtest.cmd -a res://tests/unit --ignoreHeadlessMode --headless
.\addons\gdUnit4\runtest.cmd -a res://tests/e2e --ignoreHeadlessMode --headless
.\addons\gdUnit4\runtest.cmd -a res://tests/screenshots     # then look at out/screenshots/entry_*
..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf   # read the PERF entry_* lines
```

Or hand me the session and I'll run them and fix what fails. Expect some first-run failures: about 1,500 lines of new code have not been run yet.

New tests for Stage 6:
- **Unit** (`tests/unit/entry/`): `bullet_field`, `bullet_patterns`, `entry_foes`, `entry_ship`, `run_buffs`, `buff_def`, `entry_waves`, `entry_def`, `entry_sequence`, `power_ups` and `entry_run`.
- **Added to existing unit tests:** player state (max health bonus, speed scale), armament (fire rate scale), projectile sim (damage scale), game data (entry content, cues), data lint (five new fixtures), game flow (ENTRY state), save codec (`entries_finished`) and the input map (Space).
- **e2e:**
  - `tests/e2e/entry/entry_level_test.gd`: the sequence, the spread and laser, the skip, GO IN NOW, the pulse, power-ups, the warning and threat.
  - `tests/e2e/flow/entry_flow_test.gd`: launch to the entry to the raid's insertion, buffs reaching the raid, `entries_finished` saved.
  - `tests/e2e/raid/buffs_test.gd`: each of the six buffs in a raid, plus the HUD line.
  - `tests/e2e/raid/insertion_test.gd`: the ship flying in, the crash, the character hidden until the jump, the landing.
- **Perf** (`tests/perf/entry_perf_test.gd`):
  - `entry_bullets`: the pool held at 1,500 bullets. Budget 2 ms for the step plus its draw sync.
  - `entry_peak`: the real entry at threat 100 through the brood-mother. Budget 8 ms of game CPU.
  - Both budgets are first guesses, to settle on the first run.
- **Screenshots** (`tests/screenshots/entry/`):
  - At 1080p and 1440p: flash, flight, shmup, pulse, warning, rush, impact and pause.
  - At 1080p only: the raid's insertion intro.

## Stage 6: what to playtest (after the Stage 5 one below)

**Launch:** LAUNCH on the mothership now goes through the entry. First comes a white flash, then a fast flight, then the shmup in a tall column with panels on both sides.
- **Left panel:** the hulk and its threat, your Defence Pulses, TO THE HULK with the seconds left, and the controls.
- **Right panel:** RAID BUFFS.

**Controls:**
- Left mouse fires the spread. Right mouse fires the laser, and you move at half speed while it's held.
- WASD moves. Your hitbox is the small white dot at the ship's centre.

**Enemies:** the enemies are the hulk's own creatures:
- Drifters dive in with aimed shots.
- Gullets fire fans.
- Spore pods fire rings.
- Near the end a brood-mother hovers and spins a spiral.

Everything bursts into gore.

**Power-ups:** coloured diamonds pop out of some kills, and always out of the marked ones and the brood-mother. They fly to you, and each one fills a buff slot on the right panel:
- Collect the same buff twice: it stacks (DMG +20%), up to 3 times.
- Fill all three slots, then collect a new buff: the oldest is replaced and its slot flashes white.

**Getting hit:**
- With a pulse left: the pulse goes off, the screen clears, and the pip empties.
- With no pulses left: you lose your newest buff, its slot flashes red, and you blink for a moment. You always get to the hulk.

**Your early feedback (built, Draft 35):** the stars stream past as fast as in the flight; foes die quicker (about 40% less health); when the clock runs out, a closing blast bursts every foe still on screen (no power-ups from them); and the raid now shows your ship streak in and crash into the dock wall, with a big shake and debris, before your character jumps out. Check all four.

**The smash-in:** at 30 s you'll see "PREPARE FOR INSERTION", the hull rushing up, an impact flash and a shake. The raid then fades in at the dock: your ship streaks in and crashes into the wall, and your character jumps out of the wreck. The raid HUD lists your buffs under the stats, for example "BUFFS  DMG +10%  MAGNET +25%".

**Check the buffs in the raid:** do they work? Stack DMG or SPEED to feel it. Does HEALTH start you on 115? Does OXYGEN give 20 s more?

**Pause and skip:**
- Esc in the entry pauses. GO IN NOW takes you straight in with what you have.
- After one finished entry, holding Space for 1 s skips it on the next launch (you go in with no buffs). The skip bar is on the left panel.

**Threat:** pick a high-threat hulk (60+). The entry should be busier and faster, with more power-ups.

**Write down:**
- Is it fun?
- Is 30 s right?
- Is the column too narrow at your resolution?
- Are the bullets readable?
- Are the buff numbers worth chasing?
- Are the pulses too forgiving?
- Is the smash-in too long or too short?

**Placeholders (all in-house):** the ship, the bullets, the power-up and the wreck (`tools/gen_entry_art.gd`), and 15 synthesised cues:

| Cue group | Cues |
|---|---|
| Firing and hits | `entry_spread`, `entry_laser`, `entry_foe_hit`, `entry_foe_pop`, `entry_foe_shot` |
| Your ship | `defence_pulse`, `ship_hit`, `buff_lost` |
| Power-ups | `power_up`, `buff_replaced` |
| Flight and smash-in | `entry_flight`, `insertion_warning`, `hull_impact`, `insertion_crash`, `insertion_land` |

"Bombs" are now called **Defence Pulses** everywhere.

**Not built in Stage 6:**
- The cannon view (DESIGN §2, still open).
- The Spacers' ship tree upgrades.
- Found-in-raid buffs.
- Buffs matched to loadouts.

---

# Stage 5 playtest (still to do)

When you're happy with Stage 5, sign it off and I'll merge it to `main` (merge commit) and tag `stage-05`. Stage 6 then has its own playtest and sign-off.

## Your playtest feedback (built 2026-12-11, tests not run yet)

- Quests must be accepted: COMMS shows AVAILABLE and ACCEPT on a new game. The black-box room only appears in hulks once you accept.
- The freebie SMG is grey and is never found. You keep it by extracting with it.
- New gun: the **RPG** (purple). Its rocket explodes on enemies, walls and crates, in a bigger blast than a grenade, and it can hurt you up close. It drops where the other guns drop; to try it at once, press the dev cycle-weapon key in a raid.
- The shotgun HUD counts **shells**, one per shot, and the RPG counts **rockets**.
- Hover any item for a line of flavour text under its name.
- The gun card no longer says "lost on death". The freebie note says "If you extract you keep the SMG".
- Your existing saves keep the quest as accepted. Start a new game to see it available.

## What's new since your last playtest

- **The mothership screen** replaces the hulk picker: four tabs, switched with 1-4. Esc goes to the title. Every change saves at once.
  - **LOADOUT:** YOUR GEAR or FREEBIE KIT. Click the primary gun for a list of the guns in your stash; picking one swaps them. The sidearm is always carried. The quartermaster sells ammo in lots of 50, plus stims and grenades, using bits from the pool. The cart goes back to the free ration after every run.
  - **STASH:** the pod screen's grids over your stash, with filters, click and Shift+click, Ctrl+A, and the recycler behind a confirm (R).
  - **COMMS:** Bay Boss Gideon and the flight recorder quest. HAND IN pays 250 bits and a rifle at once, and then the quest is done for good. Rewards that don't fit wait as claims and move into the stash on their own when there's room. The tab shows a yellow dot when something is waiting.
  - **LAUNCH:** three hulk cards. Left/Right or a click selects a hulk; LAUNCH or Enter sends you.
- Gideon's lines are placeholders written to your brief: hardened, and fed up that you keep wrecking his ships in hulks. They live in `godot/data/npcs/bay_boss_gideon.json` and `godot/data/quests/recover_flight_recorder.json` if you want to rewrite them.
- New sounds (synthesised placeholders): `equip`, `ship_launch`, `quest_complete`.
- Once the flight recorder is handed in, any spare recorder can be recycled for 0 bits.

## 1. Set up

```powershell
git fetch origin
git switch stage/05-mothership
git pull
$env:GODOT_BIN = "$HOME\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --headless --path godot --import   # look for ERROR / SCRIPT ERROR lines
```

A playtest build is in `build/windows/Game.exe` on the PC I built it on. On the other PC, export your own with `& $env:GODOT_BIN --headless --path godot --export-release Windows ../build/windows/Game.exe`, or play from the editor.

## 2. Test results (2026-12-11)

- Unit and e2e: **1482/1482** (was 1419). New: `armory_test`, `quest_rules_test`, `mothership_flow_test` (38 cases, replaces the picker flow test), plus lint, hulk-set, slot-action and input-map cases.
- Screenshots: **27/27**, and I looked at every image. New: `mothership_*` (loadout, freebie, chooser, stash, stash_full, recycle, comms, claims, launch).
- Data lint clean; the Godot import is clean; the Windows export opens on the title with no errors.
- Perf: **8 of 9 probes pass. The ground loot probe fails**, but not because of Stage 5:
  - It fails by the same amount on code from before Stage 5 (tag `stage-04`, and the commit that measured 0.57 ms on 12-10). It also fails the same way throttled and unthrottled.
  - This PC had just rebooted after the USB trouble. Windows logged a storage controller error and a failed hypervisor launch at boot, and the GPU driver version reads blank.
  - Details are in `docs/performance.md` ("Ground loot probe, Stage 5 close"). I haven't changed any budget or code for it.
- **Please rerun the probes** after a clean restart (or on your other PC), with the editor and browser closed:

```powershell
# from godot/
..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf
```

If ground loot still fails on a healthy PC, tell me. The pixel step is where I'd look.

## 3. Playtest script

**New game and the loadout**
- Title: NEW GAME in an empty slot. You land on LOADOUT with the freebie kit (you own no gun yet). Try YOUR GEAR: it should refuse. The gun card has no "lost on death" line, and the note reads "If you extract you keep the SMG".
- Buy some ammo and a stim with + (you have 0 bits, so it should refuse with a message), then press 4 and launch.

**Accept the quest first**
- 3: Gideon's card says AVAILABLE, with his pitch and an ACCEPT button (the COMMS dot is lit). Press 4 before accepting: the black-box room shouldn't be in any hulk map. Accept it (listen for the sound); the LAUNCH maps redraw with the room in one of them.

**A run and coming home**
- Extract with loot (F6 in a raid adds a flight recorder if the quest room is hard to find). On the pod screen, LAUNCH.
- Back on the mothership the SMG should now be yours: LOADOUT shows YOUR GEAR. The cart should be back to the free ration.

**Stash**
- 2: filter, select a few things, RECYCLE (R), confirm. Do the bits go up and the slots disappear?
- Hover items on the STASH tab and the pod screen: the second line is the flavour text (a gun shows flavour, not "Equip it on LOADOUT"). Does it fit, and does it read well?

**COMMS**
- 3: Gideon's card shows the recorder in your stash. HAND IN: you should hear the sound, see 250 bits and a rifle arrive, and Gideon's done line.
- Fill the stash to 60 first, then hand in. The rifle should wait as a claim. Recycle something and check it moves in by itself, with a line in COMMS.

**Choosing a gun**
- 1, click the primary, pick the rifle. Your old gun goes to the stash. Launch with it.

**New guns and ammo**
- In a raid, press the dev cycle-weapon key until you have the **RPG**: rockets burst on enemies, walls and crates in a bigger blast than a grenade, and hurt you up close. Is it fun, too strong or too weak?
- Cycle to the **shotgun**: the HUD should read e.g. "SHOTGUN  87 SHELLS" and drop by one per shot. Does the label fit?
- The SMG shouldn't drop any more; the RPG (purple) can.

**Launch tab**
- 4: Left/Right moves the selection, a click selects, and Enter or LAUNCH sends you. LOADOUT's LAUNCH button should take you to this tab rather than launching.

**Saves**
- Close the game on the mothership, reopen it, and CONTINUE. Is everything still there, including the quest state (accepted or done) and the hulk offer?

**Write down**
- Anything that feels slow or fiddly. Is the 1-4 / Esc / Enter scheme comfortable? Do Gideon's lines land?

## 4. After sign-off

I merge `stage/05-mothership` to `main` with a merge commit and tag `stage-05`. Then Stage 6 (the entry, `stage/06-entry`) gets its own playtest (top of this file) and sign-off, and merges the same way (tag `stage-06`).
