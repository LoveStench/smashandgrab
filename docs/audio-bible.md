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
- **Ranged enemy shot** (and wind-up, for ranged creatures that have one; the spitter does not). Readable over the swarm. [DECIDED need]
- **Bulkhead close, open, hit and break.** [DECIDED need]
- **Threat thermometer crossing the 90% line, and the horde angered state.** [DECIDED need]
- **Bits pickup** (rate-limited so a burst does not stack into noise). [DECIDED need]
- **Blueprint or rare drop sting.** [DECIDED need]
- **Enemy tells:** howler scream charge (rising, matched to the ripples) and scream, lasso throw and grab (the sound is the only warning, since it has no visual wind-up), bloater about to burst. [DECIDED need]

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
| sfx_smg_shot | SMG shot | Each SMG shot (`smg_shot`), at the muzzle | 0.07 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Light, high, rattly; 20 per second must blur into a buzz without fatigue, clearly thinner than the rifle. -11 dB, 4 voices, 30 ms gap |
| sfx_shotgun_shot | Shotgun shot | Each shotgun blast (`shotgun_shot`) | 0.5 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Wide, chunky boom with a broad noise burst; about 1.6 per second, punchier and wider than the revolver but shorter tail. -2 dB, 2 voices, 100 ms gap |
| sfx_rpg_shot | RPG shot | Each RPG rocket fired (`rpg_shot`) | 0.45 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A deep thump into a hissing whoosh as the rocket leaves: slower and heavier than any gun, about one a second. -2 dB, 2 voices, 100 ms gap |
| sfx_weapon_swap | Weapon swap (dev) | The dev key F4 cycles the primary (`weapon_swap`) | 0.11 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Click and clack of a gun being shouldered. Dev-only until loadouts; may be reused for equipping. -8 dB, 1 voice, 100 ms gap |
| sfx_revolver_shot | Revolver shot | Each revolver shot (`revolver_shot`) | 0.6 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Big, heavy boom with a sharp crack on top and a long low tail; about 1.6 per second, so each one should feel like an event and running dry is audible. -3 dB, 2 voices, 100 ms gap |
| sfx_ammo_empty | Out of ammo | Primary ammo runs out and the revolver takes over (`ammo_empty`) | 0.07 s, two clicks | WAV 16-bit mono 44.1 kHz | placeholder | Must cut through combat: gameplay-critical feel. -2 dB, 1 voice |
| sfx_melee_swing | Melee swing | Every melee swing (`melee_swing`) | 0.18 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Whoosh; varies with the melee weapon later |
| sfx_melee_hit | Melee impact | Swing connects with at least one enemy (`melee_hit`) | 0.14 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Heavy thump that sells knockback |
| sfx_dash | Dash | Player dashes (`dash`) | 0.22 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Short whoosh |
| sfx_enemy_hit | Enemy hit | A bullet hits an enemy (`enemy_hit`) | 0.06 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Quiet tick (-14 dB, 3 voices, 30 ms gap); fires hundreds of times a minute |
| sfx_enemy_death | Enemy death | A swarm enemy dies (`enemy_death`) | 0.3 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Squelch (-10 dB, 4 voices); swarm wipes must not clip |
| sfx_player_hurt | Player hurt | Player takes damage; contact bites during the 0.35 s guard after a hit are silent (`player_hurt`) | 0.25 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Loud and low (-3 dB, 1 voice, 250 ms gap); top of the mix (player damage) |
| sfx_player_death | Player death | Player goes down (`player_death`) | 0.9 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Falling tone; unmistakable |
| sfx_bullet_wall | Bullet hits wall | Projectile stops on a wall (`bullet_wall`) | 0.05 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Very quiet tick (-18 dB) |
| sfx_gore_splat | Gore burst | Every swarm death, layered on `enemy_death` (`gore_splat`) | 0.31 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Exaggerated wet burst: low thump, squelch, then a quick patter of droplets. Over the top on purpose (it sells the back-splatter). -7 dB, 4 voices, 50 ms gap; a swarm wipe must stay a wet roar, not clip |
| sfx_enemy_aggro | Enemy wakes | A sleeper wakes (agro range, hurt, or alarm) (`enemy_aggro`) | 0.35 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Wet snarl rising. -10 dB, 2 voices, 150 ms gap; a whole room waking must not stack. -10 dB, 2 voices, 150 ms gap |
| sfx_bulkhead_close | Bulkhead closes | Player presses F at an open bulkhead (`bulkhead_close`) | 0.52 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Heavy door slam. -4 dB. -4 dB, 2 voices, 100 ms gap |
| sfx_bulkhead_open | Bulkhead opens | Player presses F at a closed bulkhead (`bulkhead_open`) | 0.33 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Clunk then hiss. -6 dB, 2 voices, 100 ms gap |
| sfx_bulkhead_blocked | Bulkhead refused | F pressed but something stands in the doorway (`bulkhead_blocked`) | 0.20 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two short low beeps; reads as 'no'. -6 dB, 1 voices, 300 ms gap |
| sfx_bulkhead_hit | Bulkhead bashed | An enemy hits a closed bulkhead (`bulkhead_hit`) | 0.20 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Metal thud; -10 dB, 3 voices, 80 ms gap. -10 dB, 3 voices, 80 ms gap |
| sfx_bulkhead_break | Bulkhead breaks | A closed bulkhead reaches 0 HP (`bulkhead_break`) | 0.70 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Big crash and debris; gameplay-critical (the swarm is through). -2 dB, 2 voices, 100 ms gap |
| sfx_container_hit | Container hit | A player shot, punch or blast damages a crate or locker without breaking it (`container_hit`) | 0.12 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Short hollow knock, wood or sheet metal; clearly lighter than a bulkhead thud and distinct from `bullet_wall` so the player hears that the cover is giving. -9 dB, 3 voices, 50 ms gap |
| sfx_container_break | Container breaks | A crate or locker reaches 0 HP and bursts into loot (`container_break`) | 0.45 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Splintering crack plus falling bits; reads as "loot!" alongside `loot_burst`, and as "that cover is gone". Smaller than `bulkhead_break`. -3 dB, 3 voices, 60 ms gap |
| sfx_spitter_windup | Spitter tell | Spitter starts its wind-up (lasts `windup`) (`spitter_windup`) | 0.45 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Unused by the spitter since the 2a playtest (no wind-up); kept for ranged creatures with a `windup`. Gurgle rising in pitch; gameplay-critical tell, must cut through the swarm. -8 dB, 3 voices, 100 ms gap |
| sfx_spitter_shot | Spitter spits | Spitter fires (every 0.7 s while it holds) (`spitter_shot`) | 0.18 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Wet spit. -8 dB, 3 voices, 60 ms gap |
| sfx_enemy_shot_wall | Spit splash | Enemy shot hits a wall (`enemy_shot_wall`) | 0.12 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Quiet splat (-14 dB). -14 dB, 3 voices, 50 ms gap |
| sfx_brute_footfall | Brute step | Each brute step while on screen (every 0.55 s) (`brute_footfall`) | 0.30 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Low thud; tells you a brute is near. -6 dB, 2 voices, 120 ms gap |
| sfx_threat_warning | Threat warning | Threat crosses `threat_warning` (75%) (`threat_warning`) | 0.60 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two-note alert; gameplay-critical. -4 dB, 1 voices, 1000 ms gap |
| sfx_horde_angered | Horde angered | Threat passes the angered line (90%) (`horde_angered`) | 1.60 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Rising roar; the loudest cue in the raid. Gameplay-critical. -2 dB, 1 voices, 1000 ms gap |
| sfx_horde_calmed | Horde calmed | An angered horde's meter drains back to the hulk's base threat and the horde calms (`horde_calmed`, Draft 28) | 1.20 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Falling growl that settles into breath; the all-clear after an onslaught. Gameplay-critical. -4 dB, 1 voices, 1000 ms gap |
| sfx_low_health_heartbeat | Low-health heartbeat | Every `low_health_beat` (0.8 s) while health is at or below `low_health_fraction` (30%) (`low_health_heartbeat`, Draft 29) | 0.40 s, one-shot, replayed each beat | WAV 16-bit mono 44.1 kHz | placeholder | Low double thump (lub-dub); must cut through combat without masking bites. Gameplay-critical. -3 dB, 1 voice, 300 ms gap |
| sfx_hunters_called | Hunters called | The hulk sends hunters after a quiet spell; plays at the nearest hunter, off screen (`hunters_called`, Draft 29) | 0.90 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Distant rising screech: something is coming for you, from that side. Positional. -4 dB, 1 voice, 2000 ms gap |
| sfx_oxygen_low | Oxygen low | Oxygen drops below `oxygen_low_seconds` (`oxygen_low`) | 0.46 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Three beeps; gameplay-critical. -4 dB, 1 voices, 1000 ms gap |
| sfx_oxygen_damage | Suffocating | Each second out of oxygen (with the damage tick) (`oxygen_damage`) | 0.40 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Choking breath. -6 dB, 1 voices, 500 ms gap |
| sfx_pod_alarm_start | Pod alarm | Player enters a pod zone (alarm starts) (`pod_alarm_start`) | 0.60 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Siren sweep; it attracts the swarm, so it should sound like it. -4 dB, 1 voices, 500 ms gap |
| sfx_pod_alarm_tick | Pod countdown | Each second of the pod launch timer (`pod_alarm_tick`) | 0.06 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Short beep. -8 dB, 1 voices, 200 ms gap |
| sfx_pod_alarm_end | Pod alarm stops | Alarm stops (lingers 4 s after leaving) (`pod_alarm_end`) | 0.35 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Falling tone. -6 dB, 1 voices, 500 ms gap |
| sfx_extraction | Pod launch | The pod launches (raid won) (`extraction`) | 1.50 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Whoosh and rising thrust; a release. -2 dB, 1 voices, 1000 ms gap |
| sfx_gore_spatter | Blood lands | First droplet of each gore burst hits the floor, about 0.15-0.3 s after the death (`gore_spatter`) | 0.3 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Light patter of droplets; quiet bed under combat (-16 dB, 2 voices, 80 ms gap) |
| sfx_bloater_burst | Bloater bursts | A bloater bursts, on death or on reaching the player (`bloater_burst`) | 0.8 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Wet boom with a low drop and a long patter of gore; the blast hurts everything near, so it must be heard over a fight. -2 dB, 3 voices, 60 ms gap |
| sfx_lasso_throw | Lasso throw | A lasso throws its tendril (the only warning: no wind-up) (`lasso_throw`) | 0.16 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Fast whip crack; gameplay-critical tell, must cut through the swarm. -4 dB, 2 voices, 100 ms gap |
| sfx_lasso_grab | Lasso grab | A tendril catches the player (`lasso_grab`) | 0.3 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Wet slap and a falling tone; the player is being reeled in. -2 dB, 1 voice, 200 ms gap |
| sfx_lasso_break | Grab breaks | The grab breaks (dash, enough damage, or the lasso dies) (`lasso_break`) | 0.12 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Sharp snap; a release. -4 dB, 1 voice, 200 ms gap |
| sfx_howler_charge | Howler charging | A howler's scream passes 60% charge (on screen and awake) (`howler_charge`) | 1.6 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Rising inhale and gurgle that ends about when the scream lands; gameplay-critical (kill it now). -4 dB, 2 voices, 300 ms gap |
| sfx_howler_scream | Howler scream | A howler screams: threat +3, nests in its radius wake, 6 swarmers are summoned nearby (`howler_scream`) | 1.1 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Piercing two-tone shriek with breath noise; one of the loudest raid cues. -1 dB, 2 voices, 300 ms gap |
| sfx_nest_wake | Nest wakes | A nest becomes active (player in range, or woken) (`nest_wake`) | 0.7 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Low wet throb; something nearby has started breeding. -4 dB, 2 voices, 500 ms gap |
| sfx_nest_spawn | Nest spawns | A nest spits a round of creatures (`nest_spawn`) | 0.25 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Short wet pop; frequent, so quiet. -10 dB, 3 voices, 200 ms gap |
| sfx_nest_destroyed | Nest destroyed | A nest dies (big threat bump; its loot fountain plays `loot_jackpot` on top) (`nest_destroyed`) | 1.0 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Heavy collapse and gore patter; a reward sound. -1 dB, 1 voice, 300 ms gap |
| sfx_pack_alert | Pack alerted | A roaming pack is alerted (and wakes nests near it), or a howler scream's summons arrive (played where they arrive) (`pack_alert`) | 0.45 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two chittering calls, the second rising; a group has spotted you. -4 dB, 2 voices, 500 ms gap |
| sfx_loot_burst | Loot burst | A drop with at least one item bursts out of a kill, nest or container (`loot_burst`); bits-only drops are silent so the sound means "something worth a look" | 0.28 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A pop and a patter of small things landing; satisfying, not loud, since kills fire it often. -8 dB, 3 voices, 50 ms gap |
| sfx_loot_jackpot | Nest loot fountain | A destroyed nest's loot comes out in 3 waves (`loot_jackpot`, the nest table's `burst_cue`), on top of `nest_destroyed` | 0.6 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Four-note rising arpeggio (G C E G, below the `pickup_rare` sting so they never blur) over three patters of landing pieces 0.2 s apart, matching the waves. The biggest loot sound in the raid. -2 dB, 1 voice, 300 ms gap |
| sfx_pickup_bits | Bits pickup | Bit pixels reaching the player (`pickup_bits`, at most once per tick; a stream of pixels makes a rattle, Draft 23) | 0.04 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Tiny high tick; rate-limited so a burst becomes a light shimmer, never noise. -16 dB, 3 voices, 40 ms gap |
| sfx_pickup_power | Run power pickup | Ammo box, stim or grenade picked up (`pickup_power`) | 0.07 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two quick rising blips; practical, distinct from the bits tick. -10 dB, 2 voices, 60 ms gap |
| sfx_pickup_item | Item pickup | A common or uncommon take-home item (`pickup_item`) | 0.1 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two-note chime, a fifth up. -9 dB, 2 voices, 60 ms gap |
| sfx_pickup_rare | Rare drop sting | A rare or better item reaches the player (`pickup_rare`), with the HUD toast | 0.3 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Three-note rising sting; must cut through combat and feel like a reward. -3 dB, 1 voice, 150 ms gap |
| sfx_stim_use | Stim used | Q heals 40 over 1 s (`stim_use`) | 0.45 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Injector hiss falling away under a rising tone; relief, not a reward sting. -4 dB, 1 voice, 100 ms gap |
| sfx_kit_deny | Kit refused | Q or G refused: full health, still healing, none left, or 4 grenades already in the air (`kit_deny`); also a vending machine refusing a purchase (short of bits, or that kit item at its cap), and any refused action on the mothership (a quartermaster buy, YOUR GEAR with no gun, a story item into the recycler, an empty recycle) | 0.15 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two low falling blips; clearly "no", quieter than any reward. Distinct from `ammo_empty`'s high clicks. -8 dB, 1 voice, 150 ms gap |
| sfx_vend_buy | Vending purchase | E buys one item from a vending machine; holding E repeats it every 0.3 s (`vend_buy`); also + on the mothership quartermaster | 0.2 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A dull mechanical clunk then two bright coin ticks; clear at the repeat rate without becoming a buzz. -5 dB, 1 voice, 80 ms gap |
| sfx_pod_move | Pod screen move | Slots move between the pod and the recycler: the move buttons, Shift+click (`pod_move`), on the pod screen and the mothership STASH tab; a refused move (a quest item into the recycler) plays `kit_deny` instead | 0.03 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A soft dry tick, like a crate slid on a shelf; fine many times a minute. -12 dB, 2 voices, 30 ms gap |
| sfx_pod_recycle | Pod screen recycle | RECYCLE confirmed on the pod screen or the mothership STASH tab: the recycler's slots become bits (`pod_recycle`) | 0.45 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A crunch that falls in pitch, then three rising coin ticks as the bits count up; satisfying but brief. -4 dB, 1 voice, 200 ms gap |
| sfx_pod_launch | Pod launch | LAUNCH from the pod screen: kept items to the stash, bits to the pool (`pod_launch`) | 0.9 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A rising rocket whoosh with a low rumble that climbs; the end of the run, so it can be big. -4 dB, 1 voice, 500 ms gap |
| sfx_bit_door_open | Bit door opens | E at a bit door with enough bits: the door unlocks and slides open (`bit_door_open`) | 0.9 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A heavy lock clunk, a sliding door and a three-note chime: money well spent. -5 dB, 2 voices, 200 ms gap. Short of bits plays `kit_deny` |
| sfx_hulk_select | Hulk selected | Left, Right or a click on a hulk card in the mothership's LAUNCH tab (`hulk_select`; selecting no longer launches, Draft 32) | 0.45 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two rising blips over a short whoosh: a course is set. -6 dB, 1 voice, 200 ms gap |
| sfx_ui_select | Menu select | Moving or picking in a menu: the raid pause menu (Esc) buttons, Up and Down (`ui_select`, Stage 5 step 3); the title and mothership (tabs, kit switch, chooser) reuse it | 0.05 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | One short high blip, quiet: a menu tick, never louder than gameplay. -12 dB, 2 voices, 40 ms gap |
| sfx_run_lost | Run lost | Quitting a raid from the pause menu, confirmed (`run_lost`, Draft 30); later the title's "Last run lost" notice | 0.7 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Three falling tones over a low downward sweep: a loss, heavier than kit_deny. -4 dB, 1 voice, 500 ms gap |
| sfx_grenade_throw | Grenade thrown | G throws a frag grenade towards the cursor (`grenade_throw`) | 0.2 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Short whoosh with a pin click at the start. -6 dB, 2 voices, 50 ms gap |
| sfx_grenade_blast | Grenade blast | A frag grenade bursts, 1 s after the throw (`grenade_blast`) | 0.9 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Sharp crack into a low boom; drier and brighter than the wet `bloater_burst` so the two blasts never blur. -1 dB, 3 voices, 50 ms gap |
| sfx_rocket_blast | Rocket blast | An RPG rocket bursts on an enemy, a wall or a container, or at the end of its range (`rocket_blast`) | 1.2 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Bigger and lower than `grenade_blast` (the blast is about 1.5x the grenade's), with a longer tail; must stay distinct from the wet `bloater_burst`. 0 dB, 3 voices, 50 ms gap |
| sfx_equip | Gun equipped | Picking a stash gun in the LOADOUT tab's gun chooser: it swaps with the equipped gun (`equip`, Stage 5 step 5) | 0.25 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two metal clicks and a low slide: a gun racked into place. -6 dB, 1 voice, 100 ms gap |
| sfx_ship_launch | Launch | LAUNCH (or Enter) on the mothership's LAUNCH tab, as the launch is saved and the raid starts (`ship_launch`) | 1.1 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | A low rising roar over a widening whoosh with a thump at the start: the launcher fires. Will lead into the launch cannon sequence (Stage 6). -4 dB, 1 voice, 500 ms gap |
| sfx_quest_complete | Quest complete | HAND IN on the COMMS tab pays a quest's reward (`quest_complete`, Stage 5 step 6) | 0.55 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Four rising tones ending on a held high note: a fanfare, brighter than any loot cue. -5 dB, 1 voice, 500 ms gap |
| sfx_quest_accept | Quest accept | ACCEPT on the COMMS tab takes an offered quest (`quest_accept`) | 0.25 s, one-shot | WAV 16-bit mono 44.1 kHz | placeholder | Two rising tones, a short "you're on": smaller than the `quest_complete` fanfare it sets up. -6 dB, 1 voice, 300 ms gap |

Volumes, voice caps and minimum gaps live in `godot/data/cues.json`; the audio pool enforces them. Placeholders are synthesised by `tools/gen_placeholder_audio.gd`. Sounds are positional (AudioStreamPlayer2D, audible to 900px).

Status values: `placeholder`, `free`, `custom`.

## 5. Replace later
- Every Stage 1 sound above (all `placeholder`, synthesised).

## 6. Sourcing checklist (before adding any free asset)
1. Licence is allowed (see CLAUDE.md) and the licence text is saved in `assets/licenses/`.
2. Loudness and character fit the mix priorities above.
3. Has a row in `assets/manifest.csv` and a credit in the README.
4. Listed in the table above with enough detail (trigger, length, loop, format) for an audio specialist to replace it from this file alone.
