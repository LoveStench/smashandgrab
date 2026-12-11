# This is what you need to do next

Written 2026-12-11 (late evening). Stages 0 to 4 are merged (tags `stage-00` to `stage-04`). **Stage 5 (the mothership) is built** on `stage/05-mothership`, steps 1 to 7, and pushed. It's ready for your playtest. When you're happy, sign it off and I'll merge it to `main` (merge commit) and tag `stage-05`.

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

I merge `stage/05-mothership` to `main` with a merge commit and tag `stage-05`. Next is **Stage 6: the entry**. Its plan is ready for you: `docs/plans/stage-06-plan.html` (ten calls; copy your answers back to me).
