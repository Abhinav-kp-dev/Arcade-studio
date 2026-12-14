# Ranks, regions and dungeons

## The ladder

You start at **E**. Each rank has its guild work and then one dungeon; finishing both moves you up.

| Your rank | Guild work | Then the dungeon | You become |
|---|---|---|---|
| E | A Light in the Rain, The Missing Marker | Bellkeeper's Crypt | D |
| D | Warden of the Old Bridge | Drowned Lantern Archive | C |
| C | none yet | Rainwood Rootvault | B |

The ladder is one table, `src/shared/Config/Ranks.luau`. A player who already reached D by beating
the Warden keeps it.

## Lands open in order

Wickrest, Rainwood and a safe ring around the village (where Lantern Night is fought) are always
open. Everything else has a ward wall that only your progress removes.

| Land | Opens when |
|---|---|
| Marker Highlands | you finish A Light in the Rain |
| Bellkeeper's Heights (new, far north) | you finish The Missing Marker |
| Old Bridge Gorge | you reach rank D |
| Lantern Marsh and the Drowned Reach (far south) | you finish Warden of the Old Bridge |

The server moves you back if you get past a wall, and fast travel refuses a locked land.

## Finding a dungeon

Nobody is shown the way. No road, sign or ward wall leads to a dungeon: woods, willows and rock
have grown over the old trails, and hills stand between you and each door.

1. Finish your rank's guild work.
2. Buy that dungeon's **map** from Odile at Wickrest Goods. Until then the shop says what is
   still missing.
3. Read it. It is a chart with a red circle and a clue. Your compass shows a red **?** toward
   the circle, and stops pointing once you are inside it.
4. Search. The door is in there somewhere.

| Map | Price | On sale after |
|---|---|---|
| Bellkeeper's Crypt | 40 coin | A Light in the Rain and The Missing Marker |
| Drowned Lantern Archive | 90 coin | Warden of the Old Bridge |
| Rainwood Rootvault | 150 coin | the Archive |

The seal opens only for someone holding the map; their party may walk in with them if each has
earned that dungeon. A dungeon you have already cleared counts as found. Circles, prices and clues
are in `src/shared/Config/Maps.luau`.

## Dungeons

Walk to a dungeon's door and press **Enter**. Your party comes with you, each squad in its own
copy. Only members who have earned that dungeon can join. The Archive and the Rootvault have the
same shape; the Crypt follows it more gently (see below):

1. First hall: a wave of guardians.
2. A broken way that only your spirit can raise.
3. Second hall: a tougher wave.
4. The boss, then its chest.

If everyone falls, you return to the last door you passed and the boss recovers fully.

| | Crypt (E) | Archive (D) | Rootvault (C) |
|---|---|---|---|
| Guardians | see The Crypt below | Lantern wisps, jar crabs | Sporelings, rootlings |
| Boss | The Bellkeeper | The Archivist | Ruin Stagguard |
| Boss health (solo) | 800 | 1800 | 3000 |
| Boss damage (of your 100) | 13 | 20 | 28 |
| Warning before a blow | about 1.4 s | about 1.1 s | about 0.9 s |
| Boss moves | Bell Slam, Ringing Pulse, Mark of the Bell, Keeper's Toll | tail sweep, water spouts, lunge | antler sweep, charge, root burst, stomp |
| Second half | quicker, one more mark | calls two wisps | faster, calls sporelings |
| Sword it is tuned for | the free wooden sword | Wayfarer's steel | an Elemental sword |
| First clear | 90 coin, Bell charm | 180 coin, Tide lantern | 320 coin, Heartleaf pendant |

Replays pay less coin but still give materials. All numbers are first guesses.

A bought sword (tiers 4 and 5) makes the D and C dungeons quicker. It cannot skip the guild work.

## The Crypt

Numbers live in `Balance.Enemies` and `Contracts.crypt`; the script is `server/Contracts/Crypt`
and the building is `server/World/Crypt`. (`Dungeons.Builders.crypt` still holds the old hall:
delete the one line in `Arenas` that replaces it to go back.)

| Room | Who | Level | Health | Damage | What it does |
|---|---|---|---|---|---|
| Arena 1, the Forgotten Guard | Crystal Sprite | 6 | 32 | 8 | throws a bolt from range |
| | Pebble Golem | 6 | 80 | 11 | slow overhead slam |
| Arena 2, the Chamber of Echoes | Stone Stalker | 7 | 58 | 10 | short lunge |
| | Runic Sentry | 8 | 52 | 10 | marked shots from range |
| Throne | Abyssal Ringer (helper) | 9 | 85 | 9 | slow bell ring to jump or dodge |
| | Mountain Warden (helper) | 9 | 140 | 13 | tough, wide claw sweep |
| | The Bellkeeper | 10 | 800 | 13 | slam, ring, marks, toll |

- Arena 1: two waves (a sprite; a golem and a sprite), then the spirit wakes the bell mechanism,
  which opens the gate and raises the way across.
- Arena 2: two waves (a stalker and a sentry, twice), then someone rings the Echo Bell.
- Boss: Keeper's Toll calls the Ringer, then the Warden: two helpers in the whole fight, at most.
- Only one area attack is live at a time. Crypt creatures strike only what they can see, and mind
  only players inside their own hall. Gates only ever open.
- Each creature shows its name and level, hidden behind walls. Party health scaling is the
  game's usual one (1, 1.45, 1.85, 2.2); damage and the number of creatures do not change.
- The halls are 30 studs high (36 in the throne room) under a closed stone roof.

### Sculpted models

The crypt's monsters, boss and building pieces are also sculpted in Blender with baked colour,
roughness, metalness and normal maps:

    Blender --background --python tools/make_crypt_kit.py -- tools/crypt
    Blender --background --python tools/make_crypt_monsters.py -- tools/crypt
    Blender --background --python tools/make_crypt_boss.py -- tools/crypt
    python3 tools/write_crypt_meshes.py

Each gives `tools/crypt/<name>.glb` (not kept in git). Names: monsters `sprite pebble stalker
sentry warden ringer bellkeeper`; pieces `wall wallplain pillar arch floortile banner redbanner
lantern brazier crystals hangbell chandelier gate statue throne chest`.

**All 23 are uploaded** to the game owner's account; their asset ids are in `tools/crypt_ids.json`
and `Config/CryptMeshes`, and the crypt is built from them. A model that fails to load is drawn
from plain parts instead. After re-baking one, either upload it again as a Model and change its id,
or import the .glb by hand with Studio's 3D Importer into `ServerStorage.CryptImports` under
exactly the name above (a hand import is used ahead of the id). Then run
`tools/write_crypt_meshes.py`.

Mesh names inside a model must be kept: the game finds them by name, and a monster's meshes are
named after the joint they move with. Roblox splits a glowing mesh with several materials into
`name`, `name2`, ...; the loader puts them back together. Sizes and positions come from
`Config/CryptMeshes`, so the importer's scale does not matter.

Sculpted pieces do not collide. Unseen blocks give them collision, and where the camera could get
inside a model (pillars, door frames, gates) the block counts as opaque and is drawn at no size.

### Street lantern

The town's street lamp has a sculpted model too, made the same way:

    Blender --background --python tools/make_street_lantern.py -- tools/props --render tools/props/renders
    python3 tools/write_prop_meshes.py

It is uploaded to the game owner's account; its id is in `tools/prop_ids.json` and
`Config/PropMeshes`. If it fails to load, the game draws the part-built lamp. After re-baking,
upload the .glb again as a Model and change the id, or import it with Studio's 3D Importer into
`ServerStorage.PropImports` under the name `streetlamp` (used ahead of the id), then run
`tools/write_prop_meshes.py`. Lamps on the forest paths are scaled
down to the first height, so the oak leaves do not hide them.

## Pets

Five spirits to choose from: flame fox, sprout rabbit, tide otter, moon owl and lantern deer.
They all have the same gift.

## How the dungeons look

The Archive and Rootvault are built from the same stonework: block walls with timber posts and
beams, flagstones, hanging lanterns, fire braziers, long banners, crystals, water troughs behind
wooden fences, barrels and crates, and an open roof with vines. The Crypt has its own kit:
blue-grey stone, gold bell marks, purple and crimson banners, a bell chandelier and a closed roof
with timber trusses. Each has its own colours and emblem, so you know where you are at a glance.

| | Bellkeeper's Crypt | Drowned Lantern Archive | Rainwood Rootvault |
|---|---|---|---|
| Stone | blue-violet cut blocks | blue-green, water-stained | mossy grey, broken by roots |
| Light | amber with violet | teal and amber | gold and violet |
| Banners | purple and crimson with gold | teal with gold | red with gold |
| Emblem | bell | lantern | stag head |
| Door | a great round arch in a cliff, rune pillars, waterfall, stone aqueduct | the sunken hall's arch | a gabled stone door under the oldest tree, roots veined violet |

The Crypt's overworld door is unchanged; the Rainwood door (the Rootvault) takes the stag.

## The two new guardians

- **The Bellkeeper** is a stone golem knight: a square crown, gold-edged pauldrons, a glowing
  chest jewel, a torn crimson cape with a gold bell, a navy tabard, and a square bell hammer.
- **The Ruin Stagguard** (the Rootvault boss) is a stag centaur of stone and gold: four armoured
  legs, a standing chest, golden antlers, a segmented tail and a long antlered staff, standing on
  a rune circle. It sweeps with the staff, lowers it to charge, raises it to burst roots, and
  rears up before it stamps.

Their health, damage, warnings and moves are unchanged, so the difficulty of each rank is too.
