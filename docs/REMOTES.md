# Remote contract (frontend <-> backend)

Agree on a remote HERE before either side builds against it. Then add its name to `NAMES` in `src/shared/Remotes.luau`.

| Name | Direction | Payload | Server validates | Owner |
|---|---|---|---|---|
| Attack | client -> server | none | 0.5s cooldown, player alive, husk within 9 studs | backend |
| SpiritCommand | client -> server | `socketId: string` | string <= 32 chars, 0.5s cooldown, sender is in the active run, step is "light", socket id matches, player within 25 studs | backend |
| MissionState | server -> client | `{ step: string, text: string, runId: string? }` | n/a (display only) | backend sends, frontend renders |

`step` values: `fight`, `light`, `cross`, `claim`, `done`, `busy`.

Not remotes: accepting the contract, sealing the far anchor and claiming the reward are `ProximityPrompt.Triggered` events handled on the server.

Rules
- The server decides everything that counts (currency, damage, rewards). The client only displays.
- Never trust client arguments: check types, ranges, cooldowns, and ownership.
