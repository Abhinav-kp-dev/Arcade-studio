# Remote contract (frontend <-> backend)

Agree here first, then add the name to `NAMES` in `src/shared/Remotes.luau`.

| Name | Direction | Payload | Server checks |
|---|---|---|---|
| Attack | client -> server | none | cooldown, alive, range, facing arc, target belongs to your run |
| Dodge | client -> server | none | cooldown, alive (grants brief invulnerability) |
| Technique | client -> server | `"reed"` or `"ash"` | cooldown, alive, range, arc |
| SpiritCommand | client -> server | none | you have Flicker, cooldown, you are within range of an open socket in your run |
| Ping | client -> server | `"Follow"`, `"Danger"`, `"Light Here"` | 1.5 s cooldown, sent to your party only |
| Board | client -> server | `"accept", contractId` or `"abandon"` | near the board, unlocked, party leader, area free |
| Party | client -> server | `"invite"/"accept", userId` or `"leave"` | same server, max 4, invite expires after 30 s |
| Den | client -> server | `"buy", itemId` or `"place", itemId, slot` | enough earned coin, item owned, slot 1-6 |
| MissionState | server -> client | `{active, contract, runId, title, text, marker, progress, socket}` | display only |
| Fx | server -> client | `{kind, ...}` (hit, swing, dash, hurt, dialogue, reward, board, den, invite, ping, sound, music, cinematic, burst, shake, toast) | display only |
| Profile | server -> client | rank, reputation, coin, spirit, completed, trophies, routes, owned, den, saving | display only |
| PartyState | server -> client | `{leader, members}` | display only |

Rules: the server decides everything that counts (damage, rewards, unlocks). The client only displays and asks.
