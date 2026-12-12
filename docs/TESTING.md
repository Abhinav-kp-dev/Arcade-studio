# Manual test: Old Bridge prototype

Single-player cases were run in Studio; the two-player cases have not been. Write results at the bottom.

Setup: `rojo serve`, connect the Rojo plugin in Studio, then Test tab -> Clients and Servers -> 2 Players -> Start.
Controls: F = attack, Q = hold light, E = ProximityPrompt. Touch: on-screen buttons.

## Happy path (Player 1)
1. Walk to the brown guild board, hold E. Label says to defeat the husk. Flicker (orange orb) follows you. A red husk walks toward you.
2. Press F near the husk 4 times (15 damage each, 60 HP). Husk disappears. Label says to command Flicker.
3. Walk to the lantern at the ravine edge (x=35), press Q. Lantern lights, bridge fades in, label says cross.
4. Cross the bridge to the far anchor, hold E. Label says to return.
5. Walk back to the guild board, hold E. Expect "+50 coin, +10 reputation" and leaderstats Coin = 50.

## Failure cases
- Both clients hold E on the board at the same time: exactly one starts the run, the other sees "Another adventurer is on this contract".
- Press Q far from the lantern (more than 25 studs away): nothing happens.
- Press Q before defeating the husk: nothing happens.
- Press F far from the husk: nothing happens, husk HP unchanged.
- Spam E on the board after step 5: no extra coin, Coin stays 50.
- Player 1 leaves (or the Studio client closes) mid-run: Output shows no errors, the husk and Flicker disappear, the bridge hides again, Player 2 can accept the contract.
- Player 1 dies or falls mid-run: the run continues after respawn at the guild.
- Step into the ravine before lighting the lantern: you fall and respawn.

The greybox is built 40 studs above the ground (`HEIGHT` in `PrototypeWorld.luau`). Art must use the same height.

## Known prototype limits
- No saving. Coin and reputation reset on rejoin.
- One active run per server.
- Bridge stays visible after the first completion (the "unlocked route").

## Results
| Date | Tester | Case | Result |
|---|---|---|---|
| 2026-12-12 | Claude (Studio MCP, 1 player) | Happy path, F and Q keys, claim spam | Pass |
| 2026-12-12 | Claude (Studio MCP) | Q before accept / before husk dead / too far / bad socket, F far away | Pass, all ignored |
| 2026-12-12 | Claude (Studio MCP) | Baseplate filled the ravine | Failed, fixed by raising the world |
| 2026-12-12 | Claude (Studio MCP) | Fall in ravine, die mid-run then finish | Pass |
| | | Two players accepting at once, leaving mid-run | NOT RUN |
| | | Touch buttons on a phone | NOT RUN |
