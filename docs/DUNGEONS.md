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
copy. Only members who have earned that dungeon can join. All three have the same shape, so the
lesson carries over while the pressure rises:

1. First hall: a wave of guardians.
2. A broken way that only your spirit can raise.
3. Second hall: a tougher wave.
4. The boss, then its chest.

If everyone falls, you return to the last door you passed and the boss recovers fully.

| | Crypt (E) | Archive (D) | Rootvault (C) |
|---|---|---|---|
| Guardians | Bell bats, stonelings | Lantern wisps, jar crabs | Sporelings, rootlings |
| Boss | The Bellkeeper | The Archivist | Ruin Stagguard |
| Boss health (solo) | 800 | 1800 | 3000 |
| Boss damage (of your 100) | 13 | 20 | 28 |
| Warning before a blow | about 1.4 s | about 1.1 s | about 0.9 s |
| Boss moves | bell slam, falling tolls | tail sweep, water spouts, lunge | antler sweep, charge, root burst, stomp |
| Second half | one more toll | calls two wisps | faster, calls sporelings |
| Sword it is tuned for | the free wooden sword | Wayfarer's steel | an Elemental sword |
| First clear | 90 coin, Bell charm | 180 coin, Tide lantern | 320 coin, Heartleaf pendant |

Replays pay less coin but still give materials. All numbers are first guesses.

A bought sword (tiers 4 and 5) makes the D and C dungeons quicker. It cannot skip the guild work.

## Pets

Five spirits to choose from: flame fox, sprout rabbit, tide otter, moon owl and lantern deer.
They all have the same gift.

## How the dungeons look

All three are built from the same stonework: block walls with timber posts and beams, flagstones,
hanging lanterns, fire braziers, long banners, crystals, water troughs behind wooden fences,
barrels and crates, and an open roof with vines. Each has its own colours and emblem, so you know
where you are at a glance.

| | Bellkeeper's Crypt | Drowned Lantern Archive | Rainwood Rootvault |
|---|---|---|---|
| Stone | warm grey cut blocks | blue-green, water-stained | mossy grey, broken by roots |
| Light | orange | teal and amber | gold and violet |
| Banners | blue with gold | teal with gold | red with gold |
| Emblem | crystal cluster | lantern | stag head |
| Door | a great round arch in a cliff, rune pillars, waterfall, stone aqueduct | the sunken hall's arch | a gabled stone door under the oldest tree, roots veined violet |

**The Missing Marker lies north and A Light in the Rain lies west**, so the north door (the Crypt)
takes the crystal emblem, and the Rainwood door (the Rootvault) takes the stag.

## The two new guardians

- **The Bellkeeper** is now a stone golem knight: grey armour with gold trim, a crowned helm with
  burning eyes, red scarf and cape, a blue tabard with the crystal, a little bell at its belt, and
  a great war hammer. The hammer rests on the ground, goes back over its head before a slam, and
  swings across on a sweep.
- **The Ruin Stagguard** (the Rootvault boss) is a stag centaur of stone and gold: four armoured
  legs, a standing chest, golden antlers, a segmented tail and a long antlered staff, standing on
  a rune circle. It sweeps with the staff, lowers it to charge, raises it to burst roots, and
  rears up before it stamps.

Their health, damage, warnings and moves are unchanged, so the difficulty of each rank is too.
