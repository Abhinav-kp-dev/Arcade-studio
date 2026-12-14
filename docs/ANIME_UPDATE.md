# The anime update

The goal: the valley should look and fight like an anime world, and every dungeon should make you
want a better sword and a better outfit before you go in. Everything here is original to
Lantern Oath: no characters, outfits or names borrowed from any show.

## 1. Lanterns

- **Street lanterns**: a crooked dark post with a round paper lantern hanging from it: gold caps,
  red bands, a swaying tassel. Used everywhere `Scenery.lantern` was.
- **Park lanterns**: low stone lanterns with a curved roof and a soft glow inside.
- **Fewer of them**: each spirit den drops from seven lanterns to two, and the streets in front of
  the cottages keep every other lamp.

## 2. Outfits (the dress shop)

Sold at **Silk & Spark**, a boutique stall off the plaza, with every outfit shown on a mannequin.

| Tier | Outfit | Price | Needs | Defence | Health | Attack | Speed | Durability | Look |
|---|---|---|---|---|---|---|---|---|---|
| E | Patched Traveller | free | - | 0% | +0 | 0% | +0 | 30 | patched cloth, rope belt |
| D | Willow Tunic | 80 | rank E | 6% | +10 | 3% | +0 | 60 | green tunic, falling leaves |
| C | Tidewater Haori | 250 + 4 tide shell | rank E | 12% | +25 | 6% | +1 | 90 | wide sleeves, water drops |
| B | Emberguard Coat | 600 + 6 ember, 4 iron | rank D | 18% | +45 | 10% | +1 | 130 | long coat tails, embers |
| A | Starfall Regalia | 1400 + 8 crystal, 6 ink shard | rank C | 24% | +70 | 15% | +2 | 180 | flowing cape, falling stars |
| S | Dawnfire Sovereign | 3500 + 10 crystal, 10 ember, 8 moonleaf | rank B | 30% | +110 | 22% | +3 | 260 | sun halo, aura |

- **Defence** cuts the damage you take. **Attack** adds to sword damage. **Speed** adds to walking
  and running.
- **Durability** drops by 1 for each hit that lands on you, and by 5 if you are knocked down.
  At 0 the outfit is *torn*: it stays on you but gives nothing until repaired.
- **Repair** costs a fifth of the price, scaled by how worn it is (at least 5 coin).
- The old guard vest still works and stacks with any outfit.

## 3. Power

One number for how ready you are, shown on the guild board and at dungeon doors:

`power = 100 x sword damage x (1 + outfit attack) + maximum health + 200 x defence`

A new adventurer has 200.

| Dungeon | Rank | Monster levels | Recommended power | What should get you there |
|---|---|---|---|---|
| Bellkeeper's Crypt | E | 6 to 10 | 220 | starting gear, a vest or a Willow Tunic |
| Drowned Lantern Archive | D | 18 to 25 | 340 | forged iron, a Haori |
| Rainwood Rootvault | C | 32 to 40 | 460 | guild steel or better, an Emberguard Coat |

Monsters never scale to you: that would cancel your upgrades. Instead each dungeon is plainly
stronger than the last. The Archive's creatures gain 15% health and 10% damage over before, and the
Rootvault's 20% and 10%. Every dungeon boss also has a new last stand below a quarter health.

## 4. Guild bounties (missions for every rank)

Story contracts stay as they were. Bounties are short, repeatable jobs out in the valley, taken at
the same board. You may hold two at once; a finished one comes back after five minutes.

| Rank | Bounty | Goal | Coin | Reputation |
|---|---|---|---|---|
| E | Husk Sweep | defeat 4 husks or blots | 30 | 6 |
| E | Moonleaf Run | gather 4 moonleaf | 25 | 4 |
| E | Straw Practice | land 20 blows on training dummies | 15 | 3 |
| E | A Quiet Pond | catch 2 fish | 20 | 3 |
| D | Ink Clearance | defeat 6 ink blots | 60 | 12 |
| D | Iron for Brann | mine 6 iron ore | 55 | 10 |
| D | Ember Survey | mine 4 ember stone | 70 | 12 |
| D | Crypt Echoes | clear Bellkeeper's Crypt | 90 | 18 |
| C | Camp Breaker | defeat 14 husks or blots | 140 | 25 |
| C | Frost Harvest | mine 10 frost crystal | 130 | 22 |
| C | Tide Gatherer | gather 10 tide shell | 120 | 20 |
| C | Archive Dive | clear the Drowned Archive | 200 | 35 |
| B | Warden's Sparring | finish Warden of the Old Bridge | 260 | 40 |
| B | Root and Branch | clear the Rootvault | 400 | 60 |
| B | Legend's Hunt | defeat 30 husks or blots | 350 | 50 |

## 5. Fighting and moving

- Every swing leaves a crescent of light in your sword's colour; the third is larger and cracks
  the ground.
- Hits freeze for an instant, flash a star and count up as a combo.
- Dodge is a full roll with afterimages; running kicks up dust and widens the view; landing
  puffs a ring.
- **Oath Burst**: blows fill your oath meter. When it is full, your next third blow becomes a
  burst: three times the damage to everything around you. No extra button.

## 6. Dungeons, monsters and the park

- Every enemy has bright eyes and an aura of its element. Those close by are also drawn with a dark
  cel outline (at most 20 at once, because Roblox draws only about 31 highlights).
- **Crypt**: floating bells, blue soul fire, a moonlit stained window, a turning rune circle.
- **Archive**: floating books, great paper lanterns, rising bubbles.
- **Rootvault**: giant glowing mushrooms, a blossoming spirit tree shedding petals, fireflies.
- Each boss arrives with a title card showing its name and level.
- **Lantern Gardens**: a vermilion gate and arched bridge, blossom trees shedding petals, stone
  lanterns and fireflies.

## Costume trails

Each outfit leaves its own ribbons and particles while you move: Dustbound, Willow Wake, Tidal
Thread, Ember Wake, Astral Drift and Dawn Ascension (`Config/Trails`, drawn by
`client/Visuals/Trails`). They are only a look. Dustbound is kept light and shows nothing while you are on grass. **Settings** (the gear, or D-pad down on a pad) and
the dress shop have a Costume Trail ON/OFF switch, saved with your profile.

The images in `tools/trails` (from `tools/make_trail_textures.py`) are not uploaded yet, so
ribbons are plain gradients and particles use Roblox's stock textures. After uploading, put the
ids in `Trails.Textures`.
