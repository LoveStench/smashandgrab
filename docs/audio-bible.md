# Audio bible

Style rules, cue list and a record of every sound and music asset used. **This file is the replacement brief:** if the game is taken towards release, an audio specialist must be able to replace every asset from this file alone. Asset details (source, author, licence) live in `assets/manifest.csv`; this file lists assets by manifest id. Tags: [DECIDED], [PROPOSED], [OPEN].

## 1. Style rules
- Tone: heavy, grimy, fast. The raid should sound like wading through hell. [DECIDED in pitch]
- Music: [OPEN]. Likely a fast, driving track for the entry and an adaptive or layered track for the raid that responds to threat. [PROPOSED]
- Mix priorities (loudest to quietest, when sounds compete): player damage and warnings, enemy ranged fire, UI feedback, player weapons, swarm ambience, music. [PROPOSED]
- Swarm sound is capped: many enemies share a small pool of voices so 300 enemies do not mean 300 sounds. [PROPOSED]

## 2. Gameplay-critical cues (must be distinct at a glance)
These are synthesised in-house with scripts in `tools/` so they stay consistent and readable. Free assets cover ambience, music and most other effects. [DECIDED]

- **Escape pod alarm start, tick and end.** [DECIDED need]
- **Oxygen low and oxygen zero damage.** [DECIDED need]
- **Nest activated, nest destroyed.** [DECIDED need]
- **Ranged enemy windup and shot.** Readable over the swarm. [DECIDED need]
- **Bulkhead close, open, hit and break.** [DECIDED need]
- **Threat thermometer crossing the 90% line, and the horde angered state.** [DECIDED need]
- **Bits pickup** (rate-limited so a burst does not stack into noise). [DECIDED need]
- **Blueprint or rare drop sting.** [DECIDED need]
- **Enemy tells:** howler scream charge (rising, matched to the ripples) and scream, lasso throw and grab (the sound is the only warning, since it has no visual wind-up), bloater about to burst, spitter wind-up. [DECIDED need]

## 3. Cue list (from DESIGN.md)
**Entry:** spread shot, laser (loop), bomb, player hit, enemy shots and deaths, power-up pickup, overdrive and smash-in cutscene.
**Raid player:** revolver and weapon shots, empty click, melee swing and knockback, dash, stim, grenade throw and blast, damage, armour hit, death.
**Raid enemies:** swarmer, spitter, drifter, brute, bloater, lasso, howler and elite sounds (idle, aggro, attack, death), nest ambience, spawn, destruction.
**Raid world:** container hit and burst, loot burst, gore burst (pooled and rate-limited), magnet pull, rarity sting on a rare drop, bits pickup, consumable auto-pickup, vending machine purchase, bit door unlock, pod activation, extraction.
**UI and mothership:** pod screen open, recycle confirm, blocked-slot denied click, slot counter over-limit warning, menu navigation, comms open and close, NPC dialogue blips, quest complete, unlock purchased, save.
**Music:** mothership, map, entry, raid (low and high threat), extraction, death.

## 4. Asset table
| Manifest id | Cue or track | Trigger and where used | Length / loop | Format | Status | Replacement notes |
|---|---|---|---|---|---|---|
| sfx_rifle_shot | Rifle shot | Each rifle shot (`rifle_shot`), at the muzzle | 0.12 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Punchy and short; 15 per second must not fatigue. -8 dB, 4 voices, 40 ms gap |
| sfx_revolver_shot | Revolver shot | Each revolver shot (`revolver_shot`) | 0.6 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Big, heavy boom with a sharp crack on top and a long low tail; about 1.6 per second, so each one should feel like an event and running dry is audible. -3 dB, 2 voices, 100 ms gap |
| sfx_ammo_empty | Out of ammo | Primary ammo runs out and the revolver takes over (`ammo_empty`) | 0.07 s, two clicks | WAV 16-bit mono 44.1 kHz | placeholder | Must cut through combat: gameplay-critical feel. -2 dB, 1 voice |
| sfx_melee_swing | Melee swing | Every melee swing (`melee_swing`) | 0.18 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Whoosh; varies with the melee weapon later |
| sfx_melee_hit | Melee impact | Swing connects with at least one enemy (`melee_hit`) | 0.14 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Heavy thump that sells knockback |
| sfx_dash | Dash | Player dashes (`dash`) | 0.22 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Short whoosh |
| sfx_enemy_hit | Enemy hit | A bullet hits an enemy (`enemy_hit`) | 0.06 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Quiet tick (-14 dB, 3 voices, 30 ms gap); fires hundreds of times a minute |
| sfx_enemy_death | Enemy death | A swarm enemy dies (`enemy_death`) | 0.3 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Squelch (-10 dB, 4 voices); swarm wipes must not clip |
| sfx_player_hurt | Player hurt | Player takes contact damage (`player_hurt`) | 0.25 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Loud and low (-3 dB, 1 voice, 250 ms gap); top of the mix (player damage) |
| sfx_player_death | Player death | Player goes down (`player_death`) | 0.9 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Falling tone; unmistakable |
| sfx_bullet_wall | Bullet hits wall | Projectile stops on a wall (`bullet_wall`) | 0.05 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Very quiet tick (-18 dB) |
| sfx_gore_splat | Gore burst | Every swarm death, layered on `enemy_death` (`gore_splat`) | 0.31 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Exaggerated wet burst: low thump, squelch, then a quick patter of droplets. Over the top on purpose (it sells the back-splatter). -7 dB, 4 voices, 50 ms gap; a swarm wipe must stay a wet roar, not clip |
| sfx_gore_spatter | Blood lands | First droplet of each gore burst hits the floor, about 0.15-0.3 s after the death (`gore_spatter`) | 0.3 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Light patter of droplets; quiet bed under combat (-16 dB, 2 voices, 80 ms gap) |

Volumes, voice caps and minimum gaps live in `godot/data/cues.json`; the audio pool enforces them. Placeholders are synthesised by `tools/gen_placeholder_audio.gd`. Sounds are positional (AudioStreamPlayer2D, audible to 900px).

Status values: `placeholder`, `free`, `custom`.

## 5. Replace later
- Every Stage 1 sound above (all `placeholder`, synthesised).

## 6. Sourcing checklist (before adding any free asset)
1. Licence is allowed (see CLAUDE.md) and the licence text is saved in `assets/licenses/`.
2. Loudness and character fit the mix priorities above.
3. Has a row in `assets/manifest.csv` and a credit in the README.
4. Listed in the table above with enough detail (trigger, length, loop, format) for an audio specialist to replace it from this file alone.
