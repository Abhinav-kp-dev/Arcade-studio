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

## Not tested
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
- [ ] A close look at the Marker and Warden areas with the new trees (the contracts pass)
- [ ] A person playing it start to finish without help
