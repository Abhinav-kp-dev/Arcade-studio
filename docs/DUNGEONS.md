# Ranks, regions and dungeons

## The ladder

You start at **E**. World 1 is three stages (see "World 1 missions" below); each stage's boss is a
dungeon, and beating one moves you up.

| Your rank | What moves you up | You become |
|---|---|---|
| E | Bellkeeper's Crypt (stage 1 boss) | D |
| D | Drowned Lantern Archive (stage 2 boss) | C |
| C | nothing: the Rainwood Rootvault (stage 3 boss) gives the Portal Keystone | still C (B is for World 2) |

The ladder is one table, `src/shared/Config/Ranks.luau`. The client's board window handles rank C
having no next step: it shows "Clear the Rainwood Rootvault to claim the Portal Keystone", and
"World 1 complete: Portal Keystone" once `data.routes.keystone` is set.

## Lands open in order

Wickrest, Rainwood and a safe ring around the village (where Lantern Night is fought) are always
open. Everything else has a ward wall that only your progress removes.

| Land | Opens when |
|---|---|
| Marker Highlands | rank E (the stage 1 road runs through it) |
| Bellkeeper's Heights (far north) | you finish Find the Bellkeeper's Map (`belfry`) |
| Old Bridge Gorge | you reach rank D |
| Lantern Marsh | you defeat the Bellkeeper (`crypt`) |
| Drowned Reach (far south) | you finish Find the Archivist's Map (`vault`) |

The server moves you back if you get past a wall, and fast travel refuses a locked land.

## Finding a dungeon

Nobody is shown the way. No road, sign or ward wall leads to a dungeon: woods, willows and rock
have grown over the old trails, and hills stand between you and each door.

1. Finish the stage's three board missions and then its **map contract**.
2. The map contract hands you the dungeon's **map** (`GrantsMap`). Maps are no longer sold at
   Wickrest Goods.
3. Read it. It is a chart with a red circle and a clue. Your compass shows a red **?** toward
   the circle, and stops pointing once you are inside it.
4. Search. The door is in there somewhere.

| Map | Comes from |
|---|---|
| Bellkeeper's Crypt | Find the Bellkeeper's Map (`belfry`) |
| Drowned Lantern Archive | Find the Archivist's Map (`vault`) |
| Rainwood Rootvault | Find the Rootvault Map (`rootmap`) |

The seal opens only for someone holding the map; their party may walk in with them if each has
earned that dungeon. A dungeon you have already cleared counts as found. Circles and clues are in
`src/shared/Config/Maps.luau` (the old `Price` is unused).

## Chapter maps

This supersedes steps 3 and 4 of "Finding a dungeon" above (the red circle and compass **?**): a
map now draws a walkable route from Wickrest to a dungeon entrance that is hidden until you hold
the map. `Maps.Info[id].Clue` and `Area`/`Radius` in `Config/Maps.luau` are kept as written clue
text only.

Status when this section was written: the config, the hidden-entrance client file and the story
text exist; `client/UI/MapView.luau` and `server/Services/MapRoutes.luau` were being written by
other work and the sections about them describe the intended contract. Nothing here has been
playtested.

### The three maps

| Map (dungeon id) | Earned by | What the story says |
|---|---|---|
| Bellkeeper Map (`crypt`) | map contract `belfry`, Find the Bellkeeper's Map | The seal draws the north Watch Road from Wickrest to a hidden crypt door. |
| Drowned Archive Map (`archive`) | map contract `vault`, Find the Archivist's Map | The seal draws the south marsh road. Its margin hints at a second road that will "appear in the water-ink" once the Drowned Archivist falls: the Night Ferry to the Far Shore. |
| Rainwood Rootvault Map (`rootvault`) | map contract `rootmap`, Find the Rootvault Map | A ranger's chart of ward stones. The wards you restored in stage 3 have already awakened its route. |

A map contract needs the stage's other three contracts first (`Requires` in `Config/Contracts.luau`).
The contract's `GrantsMap` sets `data.maps[id] = true` when the run is paid (`Missions.luau`).
A cleared dungeon also counts as owned (`MapRoutes.owned`, `Maps.owned`). The wording lives in the
`Summary` strings of `belfry`/`vault`/`rootmap`, the closing `run:say` lines of
`server/Contracts/Belfry.luau`, `Vault.luau`, `Rootmap.luau`, and `Maps.Info[id].Clue`.

### Saved data

- `data.maps[dungeonId] = true`: the map is held.
- `data.mapRoutes[key] = n`: checkpoints done on a route (a number, 0 up to the route's length).
  `key = MapRoutes.key(id)` is just the id for the main route and `"id:routeId"` for an extra one,
  e.g. `"archive:ferry"` for the Night Ferry. `PlayerData` creates the table for old saves and
  sends `maps` and `mapRoutes` to the client in the `Profile` event.
- `data.routes.nightFerry = true`: set when the Drowned Archive is completed (`Missions.luau`; also
  by the one-off account grants in `Grants.luau`). The Night Ferry route on the Archive map is revealed by
  `revealAfter = "archive"`, which `MapRoutes.routesFor` checks against `data.completed.archive`.

### Route and checkpoint model

Config: `src/shared/Config/MapRoutes.luau`. One entry per dungeon id with `bounds` (world studs,
north is -Z), art `layers`, named `landmarks`, a main `route`, `extra` routes and the `entrance`.
A route is an ordered list of checkpoints `{ id, label, position, radius, kind, hint }`; reaching one
means being within `radius` studs (flat distance) of `position`. The first checkpoint is Wickrest,
the last is the entrance, and `kind = "entrance"` is labelled on the map only once reached.
The crypt route runs Wickrest, Watch Post, Crossroads, Bell Tower, Road's End, Hidden Passage, the
crypt door; the archive route Wickrest, Ferry Landing, Floodgates, Archive Stairs, the archive; the
rootvault route Wickrest, Grove Edge, Ward Stones, Root Passage, the rootvault. The Night Ferry
route (`extra`, id `ferry`) is Floodgates then the Forgotten Dock. Checkpoint positions are
starter data (the file says so) and have not been checked against the built world.
Helpers: `fraction`, `inside`, `key`, `owned`, `routesFor`, `progress`.

### Server tracker

`src/server/Services/MapRoutes.luau`: intended to watch each player who holds a map, advance
`data.mapRoutes[key]` when they reach the next checkpoint in order (positions are read on the
server, never reported by the client), save it and push the profile. At the time of writing the file
was a stub; confirm it before relying on this.

### The map screen

`src/client/UI/MapView.luau` (opened by `UIController`, refreshed with `MapView.update(profile)` on
every `Profile`). Interface: `open(id, profile)`, `close()`, `isOpen()`, `update(profile)`. It draws
the layers of `MapRoutes[id]`, the route with reached checkpoints marked, the next checkpoint's
`hint`, and the player's arrow, with the map's `style` (parchment, nautical, forest). Its controls
(pan, zoom, route tabs, close) are decided in that file and are not documented here: read it.
Unverified: not yet seen in play.

### Hidden entrances

The dungeon doors are built for everyone by `server/World/Landmarks.luau`, and every entrance group
and its prompt mark carry the `DungeonDoor` tag and a `Dungeon` attribute (the dungeon id).
`src/client/Visuals/HiddenEntrances.luau` (started from `Main.client.luau`) then hides each one
locally, for any player whose profile does not hold the map (`MapRoutes.owned`):

- parts get `LocalTransparencyModifier = 1` (their real Transparency is untouched), decals and
  textures go transparent, emitters, lights, beams, trails and guis and the Enter prompt are
  disabled, all remembered so they can be put back;
- an owned entrance is shown only while the player is within 120 studs of the door
  (`Layout.Gates[id].position`, flat distance) and hidden again beyond 150, so far doors stay quiet;
  showing fades the parts in over 1.2 s with a short lantern glow;
- parts that stream in later get the current look.

Hiding is cosmetic. Collision is not changed, so an unrevealed entrance can still be bumped into
as an invisible shape. The real lock is on the server: both the door prompt (`Missions.luau`,
distance within 30 studs of the gate) and the board's `accept` call `accept()`, which refuses a
dungeon unless `Maps.owned(id, data)` for the party leader. Party members walk in with the leader if
each has earned the dungeon's rank.

### The Night Ferry route

After the Drowned Archivist falls, `data.routes.nightFerry` is set and the Archive map's second
route appears (`extra`: Floodgates, west bank, Forgotten Dock at about (-330, 860), "The Night Ferry
sails from there"). It is the way to the Far Shore. The ferry itself is built by other work; whether
its dock and sailing exist in the world is not verified here.

### Where things are

| What | File |
|---|---|
| Routes, art, checkpoints, helpers | `src/shared/Config/MapRoutes.luau` |
| Map clues (text) | `src/shared/Config/Maps.luau` |
| Map contracts | `src/shared/Config/Contracts.luau`, `src/server/Contracts/{Belfry,Vault,Rootmap}.luau` |
| Route tracker | `src/server/Services/MapRoutes.luau` |
| Map screen | `src/client/UI/MapView.luau` |
| Door tags | `src/server/World/Landmarks.luau` |
| Hiding and reveal | `src/client/Visuals/HiddenEntrances.luau` |

## World 1 missions

The story is three stages. Each puts three missions on the Wickrest board together, in any order;
finishing all three unlocks the stage's map mission, the map reveals the boss entrance, and beating
the boss opens the next stage. A stage is worked out from the bosses already beaten, so there is no
extra save field. The stage list, order and every mission's text and reward are in
`src/shared/Config/Contracts.luau` (`Stages`, `Order`).

| Stage | Name | Difficulty | Missions (any order) | Map mission | Boss |
|---|---|---|---|---|---|
| 1 | Bellkeeper | Easy | ford, signs, watch | belfry | Bellkeeper's Crypt (`crypt`) |
| 2 | Drowned Archive | Medium | ferry, floodgates, decoy | vault | Drowned Lantern Archive (`archive`) |
| 3 | Rainwood Rootvault | Hard | grove, wards, stag | rootmap | Rainwood Rootvault (`rootvault`) |

**Board rule.** `Missions.sendBoard` sends a list with a header row per stage
(`{ header, title, note }`, the note says the boss's state) and a row per mission
(`{ id, title, kind, summary, coin, reputation, locked, why, done, stage }`). Stage 1 is always
there; stage 2 appears once `crypt` is cleared and stage 3 once `archive` is. A locked mission
shows its `why` in place of the summary; a finished one shows a tick and "Replay". Header rows are
not buttons, so selection and the gamepad cursor skip them. The older Rain, Marker and Warden
contracts stay in config and in `src/server/Contracts` but are off the board.

| Mission | Type | What you do | Coin / rep |
|---|---|---|---|
| A Light in the Rain (`ford`) | Rescue | follow the fox over the flooded ford; a fall sends you back to the near bank | 30 / 8, trophy: lantern |
| The Road That Lies (`signs`) | Scout | turn two signposts to the windmill and the wagon | 30 / 8, trophy: sign |
| A Bell for the Watch (`watch`) | Puzzle | light two lanterns, then ring the bells in the pattern the old bell plays | 30 / 8 |
| Find the Bellkeeper's Map (`belfry`) | Map contract | climb the bell tower and take the map from the cache; grants the Crypt map | 50 / 14 |
| The Ferry That Never Docked (`ferry`) | Voyage | steer the ferry between lantern pairs to the archive dock | 60 / 16 |
| Open the Floodgates (`floodgates`) | Puzzle | lower the west basin, fill the east one and ride the walkway up | 60 / 16 |
| The Archivist's Decoy (`decoy`) | Puzzle | match the ledger's seal to the right courier | 60 / 16 |
| Find the Archivist's Map (`vault`) | Map contract | take the map, then outrun the rising water; grants the Archive map | 90 / 25 |
| The Walking Grove (`grove`) | Spirit path | hold the roots apart with your spirit while you cross (needs a spirit) | 100 / 28 |
| The Three Broken Wards (`wards`) | Puzzle | restore three wards in the order the stone markers show | 100 / 28 |
| The Stag's Wake (`stag`) | Dodge | lure the stag into breaking the root barriers, dodging its charge | 100 / 28 |
| Find the Rootvault Map (`rootmap`) | Map contract | pick the map matching the seal and escape the closing chamber (needs a spirit); grants the Rootvault map | 150 / 40 |

**Rewards.** A mission pays once in full and a fraction (40% coin, 2 reputation) on a replay. A map
contract's reward carries `map = <dungeon>`, and clearing the Rootvault (`Keystone = true`) sets
`data.routes.keystone` and `data.routes.oldBridge` and sends `keystone = true`. The client shows
"Map to <dungeon> found" or "Portal Keystone claimed. Use it at the ruined Far Shore gate (World 2
is coming)" in the reward panel. Guild bounties that count clears use the new ids (see
`src/shared/Config/Bounties.luau`).

**Far Shore gate.** The ruined gate by the shrine on the Far Shore (`src/server/World/FarGate.luau`,
built from `Town.buildFarShore`) answers a touch: with the Keystone, "The Portal Keystone hums, but
World 2 has not opened yet. Come back soon."; without it, what is needed. The walk to the Far Shore
is only open once `oldBridge` is set (the Rootvault or a gift).

**Files.**

| What | Where |
|---|---|
| Stages, order, text and rewards | `src/shared/Config/Contracts.luau` |
| Rank ladder and wards | `src/shared/Config/Ranks.luau` |
| Gate positions, arena rows | `src/shared/Layout.luau` |
| Board, run engine and rewards | `src/server/Services/Missions.luau` |
| Step-by-step mission scripts | `src/server/Contracts/` (Ford, Signs, Watch, Belfry, Ferry, ...) |
| Mission arenas | `src/server/World/Arenas.luau`, `Stage1/2/3.luau` |
| Board window, reward panel | `src/client/Controllers/UIController.luau` |
| Area moods and rain | `src/client/Controllers/EffectsController.luau` |
| Gift for a friend's account | `src/server/Grants.luau` (rank C, stages 1 and 2 done, so stage 3 is left) |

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

### Town fountain

Asset id **130885878566777** (the uploaded `prop_fountain` mesh model, recorded in
`tools/prop_ids.json`).

The plaza's fountain is a sculpted three-tier lotus (stone and gold with baked PBR maps, plus flat
`water` and a small `bubble` mesh), made by `tools/make_fountain.py` into `tools/fountain/`:

    Blender --background --python tools/make_fountain.py
    python3 tools/write_prop_meshes.py

It is uploaded and loaded like the street lamp, as ArtKit `prop_fountain` (asset id in
`tools/prop_ids.json`, or a model named `fountain` in `ServerStorage.PropImports`). Its water moves
without a script on every client: `Scenery.fountain` adds ten beams (five spouts per upper bowl,
arcing down to where they land), a splash emitter at each landing, a few rising sparkles and a soft
teal light, all as instances inside the model. `Visuals/Fountain` adds a little shimmer near the
camera only (the bubble bobs, the water's transparency and colour drift, the light pulses). The
spout positions are constants at the top of that code in `Scenery.luau`; correct them from the
`points` in `tools/fountain/fountain.json` if the sculpt changes. Without the model the game keeps
the older part-built fountain.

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
