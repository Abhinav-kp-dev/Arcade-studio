# Testing Chapter 1

## Run it
The shared place already has the scripts: open Lantern Oath and press Play.
After changing code, run `rojo serve` and click **Connect** in the Rojo plugin first.

## Controls
Click/F attack, Shift dodge, R Reed Step, T Ash Arc, Q Flicker, Z/X/C pings, hold E to interact.
Phones: round buttons on the right.

## Results, 2026-12-12 (Claude through Studio MCP, one player)
Automated driver: it teleported between objectives and had boosted health during fights,
so **difficulty, pacing and walking the routes by hand are not tested**.

| Case | Result |
|---|---|
| Contract 1: log collapse, husk, rescue, reveal stones, claim | Pass |
| Contract 2: ledge route, far guards, erased sign, claim | Pass |
| Contract 2: beacon defence route and rope bridge | Pass |
| Contract 3: Orin stagger, hold light, bridge reveal, seal, rank D | Pass |
| Locked contract refused | Pass |
| Die mid-run, run continues | Pass |
| Abandon mid-run, enemies removed, accept again | Pass |
| Den: buy, place, menu, trophies, Nera lore | Pass |
| Keys F, Shift, R, T, Q, Z raise no errors | Pass |
| Walking (no teleport): log, stepping stones, ledge, town exits, both bridges | Pass after widening the stones |

## Not tested
- [ ] Two or more players: parties, shared runs, health scaling, someone leaving mid-run
- [ ] A real phone (touch layout, performance)
- [ ] Saving: Studio API access is off, so progress stayed in memory.
      Turn on Game Settings > Security > Enable Studio Access to API Services, finish a
      contract, stop, play again, and check rank and coin return.
- [ ] A person playing it start to finish without help (are the warnings readable, is Orin fair?)
