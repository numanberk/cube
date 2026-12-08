# Credits

Every asset in the game, with its source and license. Only CC0, CC-BY and OFL assets are allowed
(PLAN §4.3/§4.5), so the game can be sold. Add a line here in the same commit as the asset.
The in-game Credits screen (task 9.3) must match this file.

## Engine
Made with the Godot Engine (https://godotengine.org), © 2014-present Godot Engine contributors, © 2007-2014 Juan
Linietsky, Ariel Manzur. MIT License. Its full text and the licenses of the libraries inside the engine ship with the game
(Credits, under Licenses).

## Fonts
| File | Asset | Author | License | Source |
|---|---|---|---|---|
| `assets/fonts/InterVariable.ttf` | Inter 4.1 (variable) | The Inter Project Authors (Rasmus Andersson) | SIL Open Font License 1.1 — full text in `assets/fonts/Inter-OFL.txt` | https://github.com/rsms/inter/releases/tag/v4.1 |
| `assets/fonts/FredokaVariable.ttf` | Fredoka (variable: wght 300–700, wdth 75–125), the display font (V.1) | The Fredoka Project Authors (Milena Brandão, Hafontia) | SIL Open Font License 1.1 — full text in `assets/fonts/Fredoka-OFL.txt` | https://github.com/google/fonts/tree/main/ofl/fredoka |

## Images
| File | Asset | Author | License |
|---|---|---|---|
| `assets/images/ui/sticker.svg` | Icon sticker tile (greyscale, tinted per category in game; V.2) | Made for Cube Idle | CC0 |
| `assets/images/brand/wordmark.svg` | "Cube Idle" wordmark (V.9): outlines of Fredoka SemiBold | Cube Idle (ours; tools/make_wordmark.py) | CC0 (ours). Made from Fredoka glyph outlines: logos and artwork made with an OFL font are not bound by the OFL (OFL FAQ); Fredoka itself stays SIL OFL 1.1 |
| `assets/images/brand/icon.svg` | window/taskbar icon: an isometric sticker cube (V.9) | Cube Idle (ours; tools/make_wordmark.py) | CC0 |
| `assets/images/brand/icon.ico` | the Windows icon, made from icon.svg (10.1; tools/make_icon.gd) | Cube Idle (ours) | CC0 |
| `assets/images/brand/splash.png` | boot splash: the icon above the wordmark (V.9) | Cube Idle (ours; tools/make_splash.gd) | CC0 (ours; the wordmark: see above) |

## Audio
### Sound effects
Made for Cube Idle by `tools/make_sfx.py` (synthesised from scratch: FM electric piano, Karplus-Strong pluck,
filtered noise). Released as **CC0** by the project; no third-party material.

| File | Sound |
|---|---|
| `assets/audio/sfx/click.wav` | Cube turn clack (pitch varies in game) |
| `assets/audio/sfx/chime.wav` | Solve chime (Rhodes-style major third) |
| `assets/audio/sfx/buy.wav` | Purchase (two soft plucks) |
| `assets/audio/sfx/unlock.wav` | Unlock sting (rising arpeggio) |
| `assets/audio/sfx/hover.wav` | Button hover tick (V.9) |
| `assets/audio/sfx/press.wav` | Button press tap (V.9) |

### Music
**Placeholders** until the final soundtrack (open decision D8). Made for Cube Idle by `tools/make_music.py`
(synthesised lo-fi loops: FM electric piano, pad, bass, synthesised drums, vinyl crackle, rain). Released as **CC0**.

| File | Track | Artist | License |
|---|---|---|---|
| `assets/audio/music/practice_room.wav` | Practice Room (2×2), 70 BPM, Fmaj7–Em7–Dm7–Cmaj7 | Cube Idle (placeholder) | CC0 |
| `assets/audio/music/first_sub_20.wav` | First Sub-20 (3×3), 80 BPM, Dm9–G13–Cmaj9–A7b9 | Cube Idle (placeholder) | CC0 |
| `assets/audio/music/parity.wav` | Parity (4×4), 84 BPM, walking bass, plucked licks | Cube Idle (placeholder) | CC0 |
| `assets/audio/music/big_cube_energy.wav` | Big Cube Energy (5×5), 92 BPM, brighter drums, synth lead | Cube Idle (placeholder) | CC0 |
| `assets/audio/music/long_solve.wav` | Long Solve (7×7), 66 BPM, ambient pads, rain | Cube Idle (placeholder) | CC0 |
| `assets/audio/music/twelve_faces.wav` | Twelve Faces (Megaminx), 78 BPM, kalimba melody | Cube Idle (placeholder) | CC0 |
| `assets/audio/music/finals.wav` | Finals (World Championship), 88 BPM, celebratory, lead + kalimba hook | Cube Idle (placeholder) | CC0 |

Dev note: **Owner to supply:** the final soundtrack (open decision D8). Replace a file here and its `Content.TRACKS` entry
(title, artist, license, file) together; only CC0 or CC-BY.

## Icons
Icons from [game-icons.net](https://game-icons.net) (CC BY 3.0, https://creativecommons.org/licenses/by/3.0/).
The black background square was removed so the game can tint them; no other changes.

| File | Icon | Author | License | Source |
|---|---|---|---|---|
| `assets/icons/friend.svg` | person | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/person.html |
| `assets/icons/club.svg` | three-friends | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/three-friends.html |
| `assets/icons/robot.svg` | robot-golem | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/robot-golem.html |
| `assets/icons/competition.svg` | podium-winner | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/podium-winner.html |
| `assets/icons/factory.svg` | factory | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/factory.html |
| `assets/icons/lab.svg` | fizzing-flask | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/fizzing-flask.html |
| `assets/icons/lube.svg` | oil-can | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/oil-can.html |
| `assets/icons/stackmat.svg` | stopwatch | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/stopwatch.html |
| `assets/icons/cfop.svg` | brain | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/brain.html |
| `assets/icons/club_snacks.svg` | pizza-slice | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/pizza-slice.html |
| `assets/icons/magnets.svg` | magnet | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/magnet.html |
| `assets/icons/firmware.svg` | processor | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/processor.html |
| `assets/icons/roux.svg` | open-book | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/open-book.html |
| `assets/icons/beginner.svg` | stairs | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/stairs.html |
| `assets/icons/zz.svg` | lightning-helix | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/lightning-helix.html |
| `assets/icons/gods_number.svg` | crown | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/crown.html |
| `assets/icons/club_coaching.svg` | teacher | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/teacher.html |
| `assets/icons/robot_sparring.svg` | crossed-swords | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/crossed-swords.html |
| `assets/icons/talent_scouts.svg` | magnifying-glass | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/magnifying-glass.html |
| `assets/icons/factory_supply.svg` | cardboard-box | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/cardboard-box.html |
| `assets/icons/lab_prototypes.svg` | test-tubes | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/test-tubes.html |
| `assets/icons/sponsorship.svg` | receive-money | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/receive-money.html |
| `assets/icons/prize_money.svg` | trophy-cup | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/trophy-cup.html |
| `assets/icons/live_stream.svg` | tv | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/tv.html |
| `assets/icons/pro_team.svg` | team-upgrade | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/team-upgrade.html |
| `assets/icons/federation.svg` | globe | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/globe.html |
| `assets/icons/museum.svg` | greek-temple | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/greek-temple.html |
| `assets/icons/ai_solver.svg` | circuitry | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/circuitry.html |
| `assets/icons/orbital.svg` | satellite | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/satellite.html |
| `assets/icons/quantum.svg` | atom-core | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/atom-core.html |
| `assets/icons/locked.svg` | padlock | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/padlock.html |
| `assets/icons/speed_practice.svg` | sprint | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/sprint.html |
| `assets/icons/efficient_solving.svg` | light-bulb | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/light-bulb.html |
| `assets/icons/small_cubes.svg` | cube | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/cube.html |
| `assets/icons/big_cubes.svg` | stack | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/stack.html |
| `assets/icons/prize_focus.svg` | coins | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/coins.html |
| `assets/icons/mastery_focus.svg` | graduate-cap | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/graduate-cap.html |
| `assets/icons/pro_scrims.svg` | team-idea | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/team-idea.html |
| `assets/icons/federation_rankings.svg` | podium | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/podium.html |
| `assets/icons/stat_moves.svg` | clockwise-rotation | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/clockwise-rotation.html |
| `assets/icons/stat_trophy.svg` | trophy | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/trophy.html |
| `assets/icons/ui_settings.svg` | cog | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/cog.html |
| `assets/icons/stat_solves.svg` | the Solves icon: a small isometric cube in sticker colours (V.1) | Cube Idle (ours) | CC0 | — |
| `assets/icons/ui_close.svg` | close (×) | Cube Idle (ours, V.8) | CC0 | — |
| `assets/icons/stat_streak.svg` | small-fire | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/small-fire.html |
| `assets/icons/stat_flow.svg` | wave-crest | Lorc | CC BY 3.0 | https://game-icons.net/1x1/lorc/wave-crest.html |
| `assets/icons/stat_golden.svg` | sparkles | Delapouite | CC BY 3.0 | https://game-icons.net/1x1/delapouite/sparkles.html |
