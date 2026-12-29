# Source assets

The current game uses the original pixel sheets in `assets/game/dusk/`. The vampire is drawn by [art/vampire.mjs](../../art/vampire.mjs) in 21 rows of eight frames. The other generators use the same drawing primitives in [art/pixels.mjs](../../art/pixels.mjs). The [hunter](../../art/court.mjs) has ten rows of eight poses and an independently rotating crossbow. [Masonry](../../art/masonry.mjs) supplies the wall, jambs, piers and chains. [Moving attacks](../../art/countermeasures.mjs) share an eight-frame clock. No source pack or downloaded image is needed to regenerate these sheets.

The [gallery paintings](../../art/portraits.mjs) contain eighteen original eight-frame scenes. [Towers](../../art/towers.mjs) draws the belfry, archive and spire walls and the three new guardians on a shared atlas. The pendulums on bells and lamps use the existing bell and chain recordings.

Each new [door](../../art/thresholds.mjs) carries the same insignia as its sign and boss health bar. The [court backdrops](../../art/landmarks.mjs), [weapon poses](../../art/arsenal.mjs), [drapery](../../art/drapery.mjs), [cellar mice](../../art/critters.mjs) and [cable car](../../art/sky_ferry.mjs) use the same offline pixel tools. The game positions the cable car and combat effects from physics coordinates. These movements stay synchronized with collisions when decorative motion is off.

The retired character sheets remain in Git history. The [fireball](../game/mage/fireball.png) and [ground impact](../game/terrible_knight/ground_impact.png) still appear in the game. The former playable `crimson.png` was an AI-assisted redesign based on the Gothic Vampire sample listed below.

The original 100-second theme “Beneath the Throne” (`beneath_the_throne.ogg`) was composed and synthesized for the game in 4/4 at 96 BPM. It carries over between levels. Two original boss loops, “Sentinels” for the captain and six guardians, and “Usurper” for the regent, were generated with Sound for this game, edited for seamless playback and encoded as Ogg Vorbis. The nine new effects (bramble, fetters, flock, gargoyle, sluice, starlight, steel_echo, veil and vesper) were also made with Sound and cut for their in-game timings. Sound generated the new original menu and coronation theme “Afterglow”, the metal impacts and the crossbow mechanism. The 58.8-second edit keeps the final chord’s natural decay and eases in the next phrase to accommodate the browser’s variable restart time. The impact recordings were cut and mixed into four light plate strikes, two shield contacts and two heavy cuirass strikes. The two parts of the reload and release are separate cues, `ratchet.wav` and `bolt.wav`. The earlier theme “Steps at Dusk”, dungeon ambience and armor clinks have been removed.

All game audio is mixed at 44.1 kHz. The effects combine the sources below with synthesized transients, filtered noise, resonances and short reflections. The crouch and blood dash cues are synthesized.

Nine non-looping effects for the skill update were generated with OpenAI Sound, then trimmed, layered and mixed for this game. The hunter uses `stalker_hit.wav`, `stalker_fall.wav`, `stalker_guard.wav` and `cutlass.wav`. The player's cues are `silver_parry.wav`, `updraft.wav`, `ruby_edge.wav`, `miststep.wav` and `skill_gem.wav`. The finished audio lives under `assets/game/audio/`. The source sheets are excluded from the build.

The earlier mage animations used AI-generated character art. The fireball frames were generated procedurally, and Godot draws the ward at runtime. The six mono WAV effects (`kindle`, `fireball`, `fire_hit`, `ward`, `ward_break`, `mage_hurt`) were synthesized for this project from oscillators and filtered noise.

## Credits for the current assets and earlier prototypes

- `huntress/` — Huntress by LuizMelo, https://luizmelo.itch.io/huntress. See the [license](../game/huntress/LICENSE.txt).
- `ansimuz-legacy/` — Legacy Collection by Ansimuz: https://ansimuz.itch.io/gothicvania-patreon-collection. See the included [license](../game/castle/LICENSE.pdf).
- `gothic-vampire/` — Gothic Vampire Undead Horde by assets2D: https://assets2d.itch.io/gothic-vampire-horde-pixel-art-2d-character-sprites. The free archive contains one character sprite sheet. The author describes the sample as free for prototyping; confirm its terms before release. AI-assisted graphics.
- `dark-fantasy-tileset/` — Dark Fantasy Side-Scroller Tileset by SakPix: https://sakpix.itch.io/dark-fantasy-side-scroller-tileset. The free demo contains one PNG sheet of tiles and props. The author states that the demo permits commercial use. AI-assisted graphics.
- `audio/impact-sounds/` — Impact Sounds by Kenney, 130 sound effects. CC0: https://kenney.nl/assets/impact-sounds. See the included [license](../game/audio/KENNEY_LICENSE.txt).
- `audio/female-hurt/` — Female Hurt Grunts & Groans by AuraVoice (Nocturnal_Vanguard). CC0: https://opengameart.org/content/female-hurt-grunts-groans.
- `audio/male-hurt/` — Grunts of Male Death and Pain by thebardofblasphemy. CC0: https://lpc.opengameart.org/node/4089.
- `audio/jump-landing/` — Jump Landing Sound by MentalSanityOff, submitted by qubodup. CC0: https://opengameart.org/content/jump-landing-sound.
- `audio/dungeon-ambience/` — Dungeon Ambience by yd. CC0: https://opengameart.org/content/dungeon-ambience.
- `audio/sword-starninjas/` — 20 Sword Sound Effects (Attacks and Clashes) by StarNinjas: 10 sword attacks and 10 sword clashes, also suitable for metallic impacts or blocks. CC0: https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes.
- `audio/sword-swishes/` — Swishes Sound Pack by artisticdude: 13 light and heavy weapon swings. CC0: https://opengameart.org/content/swishes-sound-pack.
- `audio/metal-impacts/` — Metal Impact Sounds by BMacZero (Brian MacIntosh): 7 metallic impact sounds, potentially useful for armor. CC0: https://opengameart.org/content/metal-impact-sounds.
- `audio/wet-squish/` — 8 Wet Squish, Slurp Impacts by Independent.nu. The drain cue is a trimmed, slowed excerpt of `impactsplat07.mp3.flac`. CC0: https://lpc.opengameart.org/content/8-wet-squish-slurp-impacts.

Light swings use `swish-12.wav` and `swish-13.wav`, the knight's heavy swing uses `swish-3.wav`, and sword clashes use `sword_clash.4.ogg`. The earlier armor hits used `clink1_0.wav`, `clink2.wav`, and `clink3.wav` by BMacZero. The vampire's takeoff uses Kenney's `footstep_concrete_000.ogg`. The vampire's hurt cue uses 6.925–7.41 seconds of `death pain grunts.wav`. The original knight's slam used a lower-pitched cut of `jumpland.wav`, the Terrible Knight's `player-JumpAttack.png`, and the Ground Explosion atlas from Ansimuz's Legacy Collection.

The repository includes the assets used by the game and the license files listed above. Original source archives are excluded by `.gitignore`.
