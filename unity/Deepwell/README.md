# Deepwell: Unity version

This is the Unity port of the Godot game in the folder above (the Godot
version stays the main, working game, like the Unreal port in `unreal/`).
It's moved over **one phase at a time**.

| Phase | What works in Unity | Status |
|---|---|---|
| U1 | Chapter 1 built from the Godot level (all rooms, props, lights, signs, fog), walk / sprint / crouch / jump, flashlight, doors | done |
| U2 | **Better graphics** (glow, film look, shadows, quality settings), **online co-op** (Host / Join, up to 4), **items** (batteries, flares, medkits, keycards...), **story notes and tapes**, **the Long Man** (patrol, sight, hearing, chase, opens doors), **checkpoints**, **story messages**, **the 4 characters and their abilities**, sounds, settings, **sets itself up** | done |
| U2.5 | **The Deepwell car home screen** (car on the forest road, choose your character inside the car), **the newspaper intro**, **the chapter intro**, **the trunk scene** at the team's car by the station (Eli and Cole take the pistols, talk about the missing people, Eli shows the old photo of his mom and dad), **the team's talk**, **pistols** (click to shoot, R to reload; a hit stuns the Long Man), **real textures instead of silver** | done |
| **U3** | **All of Chapter 1's puzzles** (levers, buttons, things you hold, fuse boxes, card readers, keypads, breaker panels, the radio, the terminal, the darkroom, the generator, tape machines, the pressure plate, the airlock, the Morse lamp), **locked doors** (keycards, a jammed door and the crowbar), **the inventory** (a Resident Evil 4 style case: items take up space by size, with pictures and counts), **the chapter ending** in the elevator, **less shiny models** | **← now** |
| U3.5 | **The new Chapter 1** (blood, rust and dark tunnels, signs that need light, the monster sneaking up behind you, heartbeat and random scares, Ethan's chalk trail and hidden room, the new story talks, the demo ending) | written, needs a playtest in Unity |
| U3.6 | **The hospital look** (Ward Zero with the wheelchair that moves, the computer room, the lab, morgue and dorm, the missing person), **small moving things** (dust, dripping water, swinging lamps, rats) | written, needs a playtest in Unity |
| U4 | Downed / help up, hiding in lockers, the reveal cutscene | |
| U5 | Chapter 2 | |
| U6 | The Deepwell car menu, animations | |

Puzzle doors stay shut until their puzzle is solved, like in Godot. Codes
for keypads, the breaker pattern and the radio frequency are written on signs
and screens around the level once you unlock them.

## What you need (one time)

1. **Unity Hub** from unity.com/download.
2. In Unity Hub → **Installs** → **Install Editor** → **Unity 6 (LTS)**.

## First time opening it

1. In Unity Hub click **Add** → **Add project from disk** and pick this
   `unity/Deepwell` folder. (If it asks which Unity version, pick your Unity 6.)
2. Open it and wait. The first time takes a few minutes: Unity downloads the
   **glTFast** package (it reads the level file) and imports everything.
3. The project **sets itself up**: it opens the **Deepwell** scene and copies
   the character models from the Godot folder. (If anything looks wrong, use
   the **Deepwell** menu at the top → **Set Up Project**.)
4. Press **Play** (the ▶ button at the top middle).

You don't need to change any settings (the old "Active Input Handling" step
is gone: the game works with either input setting).

If there are red errors in the **Console** window, copy them to Claude.

## The Creep (Chapter 1's monster)

Model by **andriichykrii**. Its files go in `Assets/Resources/Creep/`
(`Creep.fbx` and the `creep_*` pictures). They aren't in this public repo, so
without them the game shows the Long Man. The import settings are set by
themselves; if it doesn't move, use **Deepwell > Fix the Creep Import**.

## Adding assets (Unity Asset Store and others)

Download or import an asset the normal way (Window > Package Manager > My
Assets > Download > Import). The game **puts it in the right place by
itself**: it looks at each new model's name and fills the matching slot, and
the Console says what went where, for example
`PISTOL <- Assets/LowPolyGuns/Prefabs/Glock17.prefab`.

| Slot | Used for | Names it looks for |
|---|---|---|
| Pistol | Eli's and Cole's pistol in your hand, in the trunk, pistols on the floor | pistol, handgun, glock, beretta, 1911, colt, 9mm |
| Revolver / Shotgun / SMG / Rifle | guns on the floor | revolver, shotgun, mp5, uzi, rifle, ak47, m4 |
| Flashlight | the flashlight in your hand | flashlight |
| Battery, Flare, Medkit, Keycard, Fuse, Crowbar, Gas mask, Walkie, Reel tape, Ammo, Backpack, Pouch, Fuel can, Car battery | items on the floor | the item's name (medkit, first aid, keycard, gas mask, jerry can...) |
| Notes | notes, files and posters | note, paper, document, letter, folder, clipboard |
| Doors | every door | door |
| Lockers | the lockers you hide in | locker, metal cabinet |
| Car | the team's car (home screen and at the station) | car, sedan, vehicle |
| Keypads | every keypad | keypad, code lock, numpad |
| Desks | every desk | desk, office table |
| Computers | monitors, computers, the terminal | computer, monitor, crt, pc |
| The Long Man | the monster | long man, slender, creature, monster |

Until a slot is filled, the game shows its simple placeholder shape.

**Watch out for HDRP / URP assets:** this project uses Unity's Built-in
renderer. Assets made only for HDRP or URP (for example "HDRP Lab Car" or
the "HDRP Terrain" sample) show up **pink**. Look for assets that say
"Built-in" (or "Standard shader"), or ask Claude about converting one.

**Change a slot yourself:** top menu **Deepwell > Asset Slots**. Drag any
prefab or model onto a slot, use **Turn** if it faces the wrong way and
**Size** if it's too big or small, or **Clear** to go back to the
placeholder. **Find assets in my project now** checks everything you already
have.

## Playing online with friends

- **Host:** menu → **HOST ONLINE GAME** → pick a character. The top of your
  screen shows your IP address (also on the Esc pause screen). Tell your
  friends that number.
- **Join:** menu → **JOIN ONLINE GAME** → pick a character → type the
  host's IP → **CONNECT**.
- Same Wi-Fi/house: it just works.
- Over the internet: the host forwards **port 7777 (UDP)** on their router,
  or everyone installs a free "virtual LAN" app (**Radmin VPN** or
  **ZeroTier**), joins the same network, and uses that app's IP.
- Windows may ask "Allow Unity on networks?" the first time: click **Allow**.
- To test alone: build the game (File → Build Profiles → Build), run the
  built game and host there, then press Play in Unity and join `127.0.0.1`.

## Controls

WASD move, mouse look, Shift sprint (uses stamina), Ctrl or C crouch, Space
jump, F flashlight (uses battery), E use / pick up / read (hold E for fuse
boxes, prying, repairing...), **1-4 pick what's in your hand**, **left click
use it** (shoot, battery, flare), R reload, **G drop**, **Tab inventory**, **F5 save, F9 load**, Q your
ability, Esc pause. In cutscenes: Space = next, hold Space = skip.

**Change your keys:** Settings > **CONTROLS (CHANGE KEYS)**: click a key,
then press the new one. Settings also has **Subtitles** on/off and a large
size.

**See the level without pressing Play:** Deepwell > Show Level in Scene (or the
big button in Deepwell > Asset Slots) builds Chapter 1 in the Scene view with your
assets in place. Change a slot's asset, Turn or Size and it updates by itself.
Deepwell > Hide Level Preview takes it away (it's never saved into the scene).

**Your own blood, body-part and puzzle-item assets:** import them and they go in
their slots by file name (Deepwell > Asset Slots shows every slot): floppy disk,
brass key, blood pool, blood splatter, handprints, severed arm, severed leg.
Until a slot has an asset, the game uses its simple stand-in. If a wall splatter
lies flat, set that slot's Rotation to 90 0 0.

**Saving:** F5 = quick save, F9 = quick load (or SAVE GAME / LOAD LAST SAVE in
the pause menu). The game also saves by itself at every checkpoint. On the
menu, CONTINUE goes straight back to your save (CONTINUE + HOST lets friends
join it). Online only the host saves and loads; everyone goes back together,
each with their own inventory.

**Inventory (like Resident Evil 4):** Tab opens a case made of squares. Every
item takes up space by its size (a pistol 2x2, a shotgun 5x2, a battery 1x1),
shows a picture, and the number in the corner is how many you have (or the
bullets in a gun, red when empty). Click an item to pick it up, R turns it,
click to put it down, right click cancels. Point at an item and press 1-4 to
put it on a number key (the 4 boxes at the bottom of the screen). A pouch adds
1 row, a backpack 2 rows. USE / DROP are on the right.

| Character | Ability (Q) |
|---|---|
| Eli | **Sense**: see the Long Man and your friends through walls for 6 s |
| Cole | **Strength**: hold Q on a closed door to hold it shut; the Long Man can't open it. Cole is a bit slower and louder |
| Nora | **Camera flash**: stuns the Long Man for a few seconds if he's in front of you |
| Walter | **Repair**: hold Q at a broken, flickering light to fix it |

**Lockers:** press E at a locker to hide inside, E again to get out. While
you're in, the Long Man can't see or hear you... unless he saw you climb
in: then he comes and drags you out. (Same as the Godot version.)

The Long Man wakes up when someone walks into the "RUN!" spot in the
tunnels. Crouch and turn your flashlight off to stay hidden; running is
loud. If he catches you, you go back to the last checkpoint (a medkit saves
you once).

## How it works (for learning)

- `Assets/Resources/Levels/chapter1_level.glb` is the whole level model,
  and `chapter1.json` holds the lights, doors, signs, spawn points and extra
  colliders. Both are made from the Godot level by `tools/export_for_unity.gd`,
  so **change the level in Godot** (`tools/make_chapter1.py`), re-export, and
  both versions match. Re-export (from the main folder, with Godot 4.7):
  `godot --headless -s tools/export_for_unity.gd`
- **Two versions of the level.** If the private models are there (the hospital pack,
  desks, cabinets...), the export makes `chapter1_full.json` and
  `chapter1_full_level.glb`. Unity uses those when it finds them. They stay out of
  this public repo (see `.gitignore`), so a fresh copy from GitHub shows the plainer
  `chapter1` level.
- `Assets/Scripts/` is the C# code, one job per file:

| File | Job |
|---|---|
| `SZMenuScene` | The car home screen: road, forest, car, the 4 characters in their seats, the drive to the station and the arrival cutscene |
| `SZCutscene` | Camera cutscenes with captions (chapter intro, the team's talk, the Long Man's reveal) |
| `SZTrunkScene` | The trunk scene at the team's car: the lid, the pistols, Eli's photo, the camera |
| `SZAssetSlots` / `Editor/SZAssetSlotsEditor` | Asset slots: downloaded models replace the placeholders (filled by name automatically) |
| `SZGame` | Starts everything (no scene setup needed), the menus, the HUD, reading notes |
| `SZWorld` | One chapter being played: doors, items, notes, triggers, checkpoints, the Long Man, other players, and keeping everyone in sync online |
| `SZNet` | Online: Host / Join over UDP port 7777 (no extra packages) |
| `SZLevelBuilder` | Builds the level: model + colliders, lights, signs, fog |
| `SZSmallLife` | Dust, dripping water, swinging lamps and the rats |
| `SZWardZero` | The wheelchair and the heart monitor in Ward Zero |
| `SZLevelData` | The shape of the JSON file |
| `SZPlayer` | You: moving, stamina, flashlight battery, items, abilities, getting caught |
| `SZRemotePlayer` | Another player in an online game |
| `SZMonster` | The Long Man's brain (patrol, see, hear, chase, doors, stun) |
| `SZItems` | Items on the floor, the inventory (quick slots + storage), thrown flares |
| `SZPuzzles` | Every Chapter 1 puzzle piece, the gates that wire them, code signs |
| `SZLore` | Notes, files, posters you can read |
| `SZDoor` | A door that swings open and shut |
| `SZCharacters` | The 4 characters and loading their models |
| `SZGraphics` | Quality settings and the camera effect (`Resources/Shaders/SZHorrorPost.shader`) |
| `SZAudio` | Sounds (the Godot project's .wav files, in `Resources/Audio`) |
| `SZInput` | Keyboard and mouse, whichever input setting the project has |
| `SZLightEffects` | Flickering and pulsing lights, signs that face you |
| `Editor/SZSetup` | Sets the project up the first time, and the Deepwell menu |

## Known limits in U2

- It was written without Unity open (the code was checked with a C#
  compiler against Unity's code library, but not run). Expect a few
  problems the first time: send the red Console errors to Claude.
- Brightness was guessed. Light strength is `EnergyToIntensity` in
  `SZLevelBuilder.cs`; the camera look (exposure, glow, grain, vignette) is
  at the top of `SZPostEffect` in `SZGraphics.cs`. Settings → Graphics LOW
  turns the camera effect off.
- Online play has no password; only share your IP with friends.
- The Built-in renderer is used (simple, and works on any PC). URP/HDRP can
  come later.
