# Ranks, regions and dungeons

## The ladder

You start at **E**. Each rank has its guild work and then one dungeon; finishing both moves you up.

| Your rank | Guild work | Then the dungeon | You become |
|---|---|---|---|
| E | A Light in the Rain, The Missing Marker | Bellkeeper's Crypt (north) | D |
| D | Warden of the Old Bridge | Drowned Lantern Archive (south) | C |
| C | none yet | Rainwood Rootvault (west) | B |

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
| Lantern Marsh and the Drowned Archive (new, far south) | you finish Warden of the Old Bridge |
| Rootvault Grove (north-west Rainwood) | you reach rank C |

The server moves you back if you get past a wall, and fast travel refuses a locked land.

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
| Boss | The Bellkeeper | The Archivist | The Elderwood Stag |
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
