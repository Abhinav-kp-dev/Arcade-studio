# Swords and forging

A new adventurer holds the **Recruit's wooden sword**. Fourteen more can be forged by Brann at
the smithy. Numbers live in `src/shared/Config/Swords.luau`; all of them are first guesses that
need real players.

## The loop

1. **Ask Brann.** Open the smithy, pick a sword and press *Ask Brann*. He says what to bring
   and where each thing is found. A card on the left counts your progress and a ⚒ marker points
   at the nearest source.
2. **Gather.** Chop ash logs, mine outcrops and crystals, pick moonleaf, collect shells, and
   fight husks and ink blots for their cores and shards.
3. **Forge.** Bring the materials and coin back and press *Forge*.

To forge a sword you must already own one from the tier below it. Nothing is lost on forging
except the materials and coin.

Gathering spots empty **for you only** and refill after 75 seconds, so twelve players do not
race for them. Each gives 2. Every husk or ink blot you helped to defeat gives 1.

## The ladder

| # | Sword | Tier | Damage | Swings/s | Reach | Third-blow power | Coin | Materials | Robux |
|--:|---|---|--:|--:|--:|---|--:|---|--:|
| 1 | Recruit's wooden sword | 1 Recruit | ×1.00 | 2.6 | 9.5 | none | free | | |
| 2 | Notched iron sword | 2 Ironwork | ×1.15 | 2.6 | 10 | Grit: staggers 1.5× | 40 | iron 3, wood 2 | |
| 3 | Forged iron sword | 2 Ironwork | ×1.30 | 2.4 | 10.5 | Heavy blow: staggers 2× | 150 | iron 8, wood 3, husk 2 | |
| 4 | Wayfarer's steel | 3 Guild steel | ×1.45 | 2.9 | 10.5 | Riposte: +50% on staggered foes (every blow) | 250 | iron 10, leaf 4, husk 4 | |
| 5 | Guild lantern sword | 3 Guild steel | ×1.70 | 2.6 | 11 | Oathlight: heal 8 | 400 | iron 14, wood 8, husk 8, ink 4 | |
| 6 | Thornheart | 4 Elemental | ×1.80 | 2.6 | 11 | Root 2 s, heal 4 per foe | 450 | wood 12, leaf 8, husk 8 | 49 |
| 7 | Tidecaller | 4 Elemental | ×1.80 | 2.8 | 12 | Wide wave that throws foes back | 500 | shell 10, wood 6, ink 6 | 59 |
| 8 | Frostbell | 4 Elemental | ×1.85 | 2.5 | 11 | Half speed for 3 s | 550 | crystal 10, iron 8, ink 6 | 59 |
| 9 | Emberjaw | 4 Elemental | ×2.20 | 2.1 | 11 | Burn: 30 more damage | 600 | ember 10, iron 12, husk 10 | 69 |
| 10 | Stormbolt | 4 Elemental | ×1.80 | 2.9 | 11 | Lightning leaps to 3 more foes | 650 | crystal 8, iron 16, ink 10 | 79 |
| 11 | Moonveil | 5 Legendary | ×1.90 | 3.3 | 11 | Strikes twice, refreshes dodge | 900 | shell 14, leaf 12, crystal 8, ink 10 | 99 |
| 12 | Duskfang | 5 Legendary | ×2.30 | 2.2 | 12 | Drags foes in, heals a third of damage | 1000 | ink 20, crystal 10, husk 12 | 119 |
| 13 | Sunspire | 5 Legendary | ×2.20 | 2.5 | 13 | Burst all around | 1100 | ember 16, leaf 12, crystal 10 | 129 |
| 14 | Lanternwing | 5 Legendary | ×2.20 | 2.6 | 12 | Heals you and allies 15 | 1200 | ember 14, shell 14, wood 16, husk 16 | 149 |
| 15 | Hollow Monolith | 5 Legendary | ×2.70 | 1.8 | 13 | Ground slam all around, breaks guards | 1500 | iron 24, ember 16, crystal 16, ink 20, husk 20 | 199 |

Damage multiplies the three blows (12, 12, 20) and the Reed Step and Ash Arc techniques. The
warden cannot be rooted or thrown, and frost slows him only a little.

Robux prices are suggestions. The price players see is the one set on the Game Pass.

## Where materials come from

| Material | Where |
|---|---|
| Ashwood | fallen logs just west of the village and in Rainwood |
| Iron ore | outcrops along the north road and in Rainwood |
| Moonleaf | glowing herbs all over the valley |
| Frost crystal | the Marker Highlands, up the north ramp |
| Ember stone | the Old Bridge Gorge, east |
| Tide shell | Lantern Marsh, south |
| Husk core | husks |
| Ink shard | ink blots |

## Trying a sword

Both training grounds have all fifteen swords racked inside the front fence. Stand by one and
press *Try it*. It fights like the real thing, and goes back when you leave the ground.

## Swings

Each sword has its own three-move combo (`src/client/Visuals/Swings.luau`). Light swords jab
and spin, heavy ones wind up and slam with both hands. How long each move lasts and when it
strikes are in `Swords.Moves`, which the server and the animation both read, so damage lands
with the blade. The third blow has to finish before the next one starts.

## Robux

The ten Elemental and Legendary swords can also be bought outright. This is a **shortcut, not
an extra**: every one of them can be forged by playing. It is still a purchase that makes you
stronger sooner, which goes further than `LANTERN_OATH_GUIDE.md` allowed; that was a
deliberate decision on 13 December 2026.

Each is a **Game Pass**, so Roblox remembers who owns it even if a save is lost. The Robux
button stays hidden until the pass id is filled in:

1. Publish the place.
2. In Creator Hub, open the experience, then **Monetization → Passes**, and create one pass per
   sword with a picture, name and price.
3. Put each pass on sale and copy its id.
4. Paste it into that sword's `pass = 0` in `src/shared/Config/Swords.luau` and publish again.

The server offers the pass, and grants it for the session when Roblox reports the purchase. On
every later join it asks Roblox whether you own it. Pass swords are never written into the
save.

**Not tested:** a real purchase. It needs the passes to exist.
