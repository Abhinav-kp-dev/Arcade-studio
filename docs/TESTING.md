# Testing

## Run it
The shared place already has the scripts: open Lantern Oath and press Play.
After changing code, run `rojo serve` and click **Connect** in the Rojo plugin first.

## Controls
Click/F attack, Shift dodge, V run, R Reed Step, T Ash Arc, Q spirit, Z/X/C pings, hold E to interact.
Phones: round buttons on the right.
Testers: on the server, set the `StartLanternNight` attribute on Workspace to start the event at once.

## Results, 2026-12-13 (Claude through Studio MCP, one player)
Automated driver: it teleported between objectives and had boosted health during fights,
so **difficulty, pacing and walking across the whole valley by hand are not tested**.

| Case | Result |
|---|---|
| Rescue refused from far away; rescue at the hiding spot; choose species and name; spirit follows | Pass |
| Twelve cottages claimed by made-up residents, 13th refused, freed plot reused (edit mode) | Pass |
| Own cottage: travel home, place furniture, open the furniture window | Pass |
| Great lantern relight, travel to it, unlit lantern refused | Pass |
| Roaming camp fight pays coin; moonleaf gathering | Pass |
| Contract 1: log collapse, husk, lantern, reveal stones, claim | Pass |
| Contract 2: ledge route, far guards, erased sign, claim | Pass |
| Contract 3: Orin stagger, hold light, bridge reveal, seal, rank D | Pass |
| Far Shore refuses a player without the route; ravine bridge walkable after it | Pass |
| Lantern Night: announcement, waves, reward, daylight returns | Pass |
| Twelve private mission areas built at once (10-36 ms each) and cleared | Pass |
| Placement audit (edit mode): no floating, buried or on-road trees, rocks, lamps or buildings | Pass |
| Walk into the guild; contract board and party table open; roll of honour lists players | Pass |
| Cottage door opens and roof fades; bed, fire, lamps, spirit cushion, daily mail | Pass |
| A resting spirit gets up when its owner leaves home, and still relights a lantern | Pass |

## Results for the village, shops and dense forest (one player)
| Case | Result |
|---|---|
| Own door lets you in; another cottage blocks you; teleporting inside moves you out | Pass |
| Lantern Night runs on a road outside the fence; no enemy entered the village | Pass |
| Spirit rests in its pet house; play raises bond | Pass |
| Placement audit with the dense forest and shops | Pass |

## Results for creature movement, pet house and shopping (one player)
| Case | Result |
|---|---|
| All creature and villager models face forward in a lineup | Pass |
| Spirit faces where it walks, stays on the ground, looks at you when you stop | Pass |
| Husks face where they walk and face you while attacking; none stack | Pass (2 of 26 walking samples off while turning) |
| Iron longsword bought, dummy damage 12 to 15; refusals without coin; treat bought | Pass |
| Pet house: walk in, feed, play, rest; spirit settles in the nest facing out | Pass |
| All three contracts, no script errors | Pass |
| Placement audit | Pass |

## Results for the new forest trees (one player)
| Case | Result |
|---|---|
| Placement audit: nothing crowding, on a road, floating or in a roof | Pass (two hillside trunks sunk about 3 studs) |
| Leaves show from both sides in play; crowns fade when they would hide you | Pass |
| All three contracts with the new trees in the mission areas, no script errors | Pass |
| World size, after planting about 2,500 trees (was 1,670) | about 31,200 parts |
| Triangles drawn in the forest, at three fixed viewpoints | 5 to 14 million (3 to 9 million before the extra trees) |

Frame rate could not be judged: Studio held 15 per second with the trees shown or hidden.

## Results for the new cottages and shops (one player)
| Case | Result |
|---|---|
| All twelve cottages are the same house; your own door lets you in and the roof fades | Pass |
| Another cottage keeps you out, and teleporting inside moves you out | Pass |
| Rest, fire, lamps, mailbox, arrange furniture; pet house prompts offered | Pass |
| Walk up to each counter and open the shop; buy a treat; refused when too far or short of coin | Pass |
| The honour roll board shows your name and rank | Pass |
| Placement audit | Pass (the same two hillside trunks sunk about 3 studs) |
| World size, before the training grounds | about 44,200 parts, up from 31,200 |

## Results for the two training grounds (one player)
| Case | Result |
|---|---|
| Seven dummies spawn (four padded, three straw) and all take hits | Pass |
| The fences stop you; the pavilion steps can be walked up | Pass |
| Walking in through the gate of the red ground | Pass |
| Walking in through the gate of the blue ground | Not confirmed: the one scripted walk ended elsewhere |

## Results for the fifteen swords and forging (one player)
| Case | Result |
|---|---|
| A new player holds the wooden sword | Pass |
| Order, gather wood, iron and coin, forge the notched iron sword; materials and coin taken | Pass |
| Refused without coin; order ignored away from the smithy | Pass |
| All fifteen on the straw dummies: damage rises with tier, area powers reach three | Pass |
| Swings play on the real attack key, spins and two-handed moves included | Pass |
| Chasing husk over 1.2 s: 10.8 studs normally, 5.4 frost-slowed, 0 rooted | Pass |
| Tide throws a husk back 8.5 studs; Emberjaw burns; Duskfang heals; husks drop cores | Pass |
| A sword off the training rack, returned on leaving the ground; it still hits dummies | Pass |
| Damage arrives with the blade (about 0.07 s after it, on one machine) | Pass |
| Sword tip stays above the floor at the moment each move lands (leap slam touches it) | Pass |
| The 27 new gathering spots: dry and clear | Pass |
| All three contracts again after the combat changes, ending at rank D | Pass |
| World size, with the training grounds and racks | about 48,900 parts |

## Results for ranks, warded lands, dungeons and pets (one player)
Ranks and lands were set through a temporary test script; fights were driven by a script that
teleports to step out of marks, so it dodges faster than a person can.

| Case | Result |
|---|---|
| A new player sees six ward walls; walking or teleporting into each land moves you back | Pass |
| Walls open in order: Highlands and Heights, then gorge, then marsh and waters, then grove | Pass |
| Fast travel to a lit lantern in an open land works; in a warded land it is refused | Pass |
| Orin's contract is refused at rank E and plays through at rank D, Far Shore included | Pass |
| The other two contracts and the spirit rescue | Pass |
| Each dungeon door to chest, ending at ranks D, C and B, with its trophy and coin | Pass |
| Crypt boss with the wooden sword: dodging 24 s. Never dodging: won in 19 s, lowest health 75 | Pass |
| Archive boss with Wayfarer's steel: dodging 36 s. Never dodging: died, boss at 332 of 1800 | Pass |
| Rootvault boss with Frostbell: dodging 60 s. Never dodging: died, boss at 2074 of 3000 | Pass |
| All five pets follow and stand at the right height; no script errors | Pass |
| Each dungeon has its own dusk and haze inside, and the valley's light returns on leaving | Pass |
| All six trophies fit on the mantel (edit mode; the sign, charm and pendant were reshaped after) | Pass |
| World size with the two new lands | about 53,300 parts |

## Results for the sculpted pets (one player)

| Check | Result |
|---|---|
| Five uploaded models load; each pet assembles with its joints and faces forward | Pass |
| Each follows and stands on the ground; no script errors | Pass |
| Resting in the pet house (fox, deer and otter looked at by eye) | Pass |
| Pets add nothing to server start-up (3.6 to 3.8 s with or without them) | Pass |

## Results for the remodelled dungeons and Lantern Gardens (one player)

| Check | Result |
|---|---|
| Crypt, Archive and Rootvault played by the test driver from door to chest; rank E to D, D to C and C to B | Pass |
| Health was raised to 100,000 for these runs, so they do not test difficulty | (note) |
| Walking up to each dungeon door from in front of it | Pass |
| Gate, bridge and jetty walked; swimming out of the pond; sitting on a bench and a swing | Pass |
| All seven fishing spots; reeling early; walking away; ignoring a bite; the catch board | Pass |
| A wish lantern drifts; a second one straight away is refused | Pass |
| A new recruit is moved back off the widened west and east edges | Pass |
| Camp husks still walk at a player; no script errors | Pass |
| Parts in one dungeon: about 2,500 to 2,900 (was 600 to 850); lights 22 (was 17 to 19) | (measured) |
| Parts in the world: about 60,200 (was 53,300) | (measured) |

## Results for the hidden dungeons and maps (one player)

| Check | Result |
|---|---|
| No road, boardwalk or ward wall leads to a dungeon; eye-level views from each approach do not show the door (the Crypt and Archive fronts still show from high above) | Pass |
| A pathfinder walks to all three doors through the new woods, hills and water | Pass |
| Maps: refused before the guild work, bought after, coin taken once, chart and clue open | Pass |
| A door without its map stays shut; with it the party is let in (Crypt and Rootvault) | Pass |
| Compass "?" points at the marked land and stops inside it | Pass |
| The grant for LUCIFER_DEVIL699, applied to a test profile: rank C, supplies, every land open, given once; on joining, the deer Amber is at heel | Pass |
| Parts in the world: about 59,800 | (measured) |

## Results for the anime update (one player, Studio; progress was set by a temporary test script)

| Check | Result |
|---|---|
| Outfit shop: refused without coin; buy, wear, mend, take off; defence, health and speed apply; a torn outfit gives nothing | Pass |
| Bounties: two held at most, third refused; kills and dummy blows count and pay once; cooldown starts | Pass |
| Power shown for the player; boss title card; a boss under a quarter health enters its last stand | Pass |
| Oath meter fills on dummy blows; combo counter; sword crescents and the burst ring by eye | Pass |
| Double jump flips and rises about 15 studs (single jump 10); dodge flips; jump then dodge dashes in the air | Pass |
| Monster outlines and auras, floating bells, books and lanterns, mushrooms and blossom trees, garden gate and bridge, by eye | Pass |
| Fight screen, outfit shop and guild board on a simulated iPhone 14 | Pass |
| Outlines: 8 in an eight-foe arena, none on training dummies, and the white hit flash still fires | Pass |
| No script errors in these runs | Pass |

## Results for the costume trails (one player, Studio)

| Check | Result |
|---|---|
| All six trails appear while running and stop when you stand still | Pass |
| OFF removes ribbons and particles at once, moving or idle; ON brings them back | Pass (mouse, simulated iPhone tap) |
| Controller D-pad down opens Settings, B closes it | Pass (keys sent by Studio, no real pad) |
| Two quick taps leave the switch matching the trail | Pass |
| Server ignores wrong values and changes faster than 0.5 s | Pass |
| OFF survives a respawn; a torn outfit has no trail until mended | Pass |
| No pile-up after 20 toggles, six outfit changes and respawns | Pass |

Not tested: two players, rejoining (Studio cannot save), switching the toggle with a real
controller, frame rate on a real phone. Footprints were dropped on request.

## Results for the remodelled outfits (one player, Studio)

The six outfits are sculpted by `tools/make_outfits.py` and uploaded from `tools/outfits`
(ids in `tools/outfits/ids.json`, written into the game by `tools/write_outfit_models.py`).

| Check | Result |
|---|---|
| All six load as meshes, are worn from the shop and survive a respawn | Pass |
| Stats, names, tiers and prices unchanged | Pass |
| Hanging pieces stir at rest, stream back when running, lift in a jump and settle | Pass (measured with the Traveller and the old S outfit) |
| Take off and wear again at the counter | Pass (Traveller) |
| Shop window and Traveller on a simulated iPhone 14 | Pass |

## Results for the phone tuning (one player, Studio's device simulator)

| Check | Result |
| --- | --- |
| iPhone 7 and Samsung Galaxy A06, town and crypt: smallest HUD text 11 px or more | Pass |
| No HUD panel takes a touch meant for the jump button or the move stick (town) | Pass |
| Crypt played to the chest after the changes, desktop view, no script errors | Pass |

What phones now get: fewer particles and monster outlines, far monsters animated every third
frame, a lighter dungeon, larger small text and a narrower speech box. For everyone, the server
turns off touch checks and the shadows of very small parts. The simulator has the phone's screen
size only, so frame rate and heat still need a real phone.

## Results for the sculpted crypt (one player, Studio, desktop view)

| Check | Result |
| --- | --- |
| All 23 uploaded models load with their texture maps | Pass |
| Crypt played from the door to the chest: waves, gates, boss, chest, rank D, no script errors | Pass |
| Camera stops at door frames, pillars and closed gates (checked at the first hall's gate) | Pass |

## Not tested
- [ ] Two or more players seeing each other's outfits and cloth
- [ ] Frame rate on a real phone: an outfit is 31,000 to 47,000 triangles
- [ ] Sword swings and the dodge flip in the long coats (watch for clipping)
- [ ] A torn sculpted outfit, by eye
- [ ] A person fighting the three dungeons at normal health with the new monster levels (balance)
- [ ] The oath burst's triple damage against a live enemy, and how often the meter fills in a real fight
- [ ] Outfit capes, tails and wings moving on another player's screen
- [ ] Each of the fifteen bounties: only the kill and dummy kinds were played through
- [ ] Frame rate with the auras, motes and floating props on a real phone
- [ ] The new dungeon light seen by entering on a real run (the values were previewed by hand)
- [ ] The friend's grant on their own account, and it surviving a rejoin (Studio cannot reach the save store)
- [ ] A person finding a dungeon from the map and clue alone
- [ ] A party member who holds no map walking in with the leader
- [ ] Two players fishing: one spot each, and the "someone is fishing" message
- [ ] The two new bosses' attacks watched live by a person (checked as posed stills and one fight)
- [ ] The gardens and new dungeons on a phone, and their frame rate
- [ ] Lantern Night on the south road beside the gardens
- [ ] A fish record surviving a rejoin
- [ ] The dungeons fought by a person, and the hall waves at normal health
- [ ] Walking from the village to the three dungeon doors by hand
- [ ] A party with mixed ranks entering a dungeon
- [ ] The reshaped sign, charm and pendant on the mantel, by eye
- [ ] The pets' motions watched live by a person (they were checked as posed stills)
- [ ] The rabbit and owl resting in the pet house, by eye
- [ ] A wipe in a dungeon (back to the last door, boss recovers), dungeon replays and their pay
- [ ] The new roaming camps and gathering spots in the Heights and the Waters
- [ ] Lantern Night with the ward walls up, and starting while someone is in a dungeon
- [ ] A real Robux purchase (the Game Passes do not exist yet)
- [ ] Forging anything above the notched iron sword by gathering for it
- [ ] Swords and materials surviving a rejoin, and the old four swords carrying over
- [ ] Seeing another player's sword swings; the forge window on a phone
- [ ] The blue training ground's gate, walked by hand
- [ ] The cottage door, roof fade and lock since the shared stone and slate code was split out
- [ ] Drinking a tonic (H), armour, the two dearest swords, furniture from the shop
- [ ] Frame rate in the dense forest (about 44,000 parts and up to 14 million triangles in the forest)
- [ ] Two or more real players: parties, shared runs, health scaling, leaving mid-run, visiting a cottage.
      One attempt with 4 Studio windows ended early when the server window closed, so there is no result.
- [ ] Contract 2's beacon route on the current build
- [ ] A real phone (touch layout, performance in the big valley)
- [ ] Saving: Studio API access is off, so progress stayed in memory.
      Turn on Game Settings > Security > Enable Studio Access to API Services, finish a
      contract, stop, play again, and check rank, coin, spirit and lanterns return.
- [ ] Leaving a lantern at another player's cottage (needs two players)
- [ ] Frame rate with the larger forest on a phone or an older computer
- [ ] Enemy name labels by eye: set to a fixed screen size, but Studio's screenshot tool does not draw them
- [ ] A person playing it start to finish without help
