# Audio bible

Style rules, cue list and a record of every sound and music asset used. **This file is the replacement brief:** if the game is taken towards release, an audio specialist must be able to replace every asset from this file alone. Asset details (source, author, licence) live in `assets/manifest.csv`; this file lists assets by manifest id. Tags: [DECIDED], [PROPOSED], [OPEN].

## 1. Style rules
- Tone: heavy, grimy, fast. The raid should sound like wading through hell. [DECIDED in pitch]
- Music: [OPEN]. Likely a fast, driving track for the entry and an adaptive or layered track for the raid that responds to threat. [PROPOSED]
- Mix priorities (loudest to quietest, when sounds compete): player damage and warnings, enemy ranged fire, UI feedback, player weapons, swarm ambience, music. [PROPOSED]
- Swarm sound is capped: many enemies share a small pool of voices so 300 enemies do not mean 300 sounds. [PROPOSED]

## 2. Gameplay-critical cues (must be distinct at a glance)
These are synthesised in-house with scripts in `tools/` so they stay consistent and readable. Free assets cover ambience, music and most other effects. [DECIDED]

- **Combat lock on and off** (looting disabled, then enabled). [DECIDED need]
- **Escape pod alarm start, tick and end.** [DECIDED need]
- **Oxygen low and oxygen zero damage.** [DECIDED need]
- **Nest activated, nest destroyed.** [DECIDED need]
- **Ranged enemy windup and shot.** Readable over the swarm. [DECIDED need]
- **Bulkhead close, open, hit and break.** [DECIDED need]
- **Threat milestones.** [PROPOSED]

## 3. Cue list (from DESIGN.md)
**Entry:** spread shot, laser (loop), bomb, player hit, enemy shots and deaths, power-up pickup, overdrive and smash-in cutscene.
**Raid player:** pistol and weapon shots, empty click, melee swing and knockback, dash, stim, grenade throw and blast, damage, armour hit, death.
**Raid enemies:** melee, ranged, flyer and elite sounds (idle, aggro, attack, death), nest ambience, spawn, destruction.
**Raid world:** loot burst, consumable auto-pickup, item pick-up and eject, convert to bits, vending machine purchase, bit door unlock, pod activation, extraction.
**UI and mothership:** menu navigation, comms open and close, NPC dialogue blips, quest complete, unlock purchased, save.
**Music:** mothership, map, entry, raid (low and high threat), extraction, death.

## 4. Asset table
| Manifest id | Cue or track | Trigger and where used | Length / loop | Format | Status | Replacement notes |
|---|---|---|---|---|---|---|
| (none yet) | | | | | | |

Status values: `placeholder`, `free`, `custom`.

## 5. Replace later
- (none yet)

## 6. Sourcing checklist (before adding any free asset)
1. Licence is allowed (see CLAUDE.md) and the licence text is saved in `assets/licenses/`.
2. Loudness and character fit the mix priorities above.
3. Has a row in `assets/manifest.csv` and a credit in the README.
4. Listed in the table above with enough detail (trigger, length, loop, format) for an audio specialist to replace it from this file alone.
