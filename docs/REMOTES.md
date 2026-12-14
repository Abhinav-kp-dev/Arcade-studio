# Remote contract (frontend <-> backend)

Agree here first, then add the name to `NAMES` in `src/shared/Remotes.luau`.

| Name | Direction | Payload | Server checks |
|---|---|---|---|
| Attack | client -> server | none | cooldown, alive, range, facing arc, target belongs to your run |
| Dodge | client -> server | none, or `"jump"` for a double jump | cooldown, alive (a dodge grants brief invulnerability; `"jump"` only shows others the flip) |
| Technique | client -> server | `"reed"` or `"ash"` | cooldown, alive, range, arc |
| SpiritCommand | client -> server | none | you have a spirit, cooldown, you are near an open socket in your run or a great lantern |
| Ping | client -> server | `"Follow"`, `"Danger"`, `"Light Here"` | 1.5 s cooldown, sent to your party only |
| Board | client -> server | `"accept", contractId`, `"abandon"`, `"bounty", id` or `"dropBounty", id` | near the board (guild contracts only; dungeons start at their own door), unlocked by rank, party leader, a free arena slot (12 per contract); bounties: rank, at most 2 held, not cooling down |
| Party | client -> server | `"invite"/"accept", userId` or `"leave"` | same server, max 4, invite expires after 30 s |
| Shop | client -> server | `"buy", itemId`, `"use"` (drink a tonic), `"outfitBuy", id`, `"outfitWear", id` (`""` takes it off) or `"outfitMend", id` | at that shop's counter to buy or mend, enough coin and materials, rank high enough for an outfit, outfit owned to wear, 0.2 s apart |
| Forge | client -> server | `"order"`, `"forge"`, `"equip"` or `"robux"`, then a sword id | order and forge at the smithy; materials, coin and tier; sword owned to equip; 0.2 s apart |
| Settings | client -> server | `"trail"`, `true` or `false` (show the costume trail) | a boolean only, 0.5 s apart; saved with the profile |
| Den | client -> server | `"buy", itemId` or `"place", itemId, slot` | enough earned coin, item owned, slot 1-6 |
| Spirit | client -> server | `"rescue"` or `"choose", species, nameIndex` | no spirit yet, near your hiding spot, species and name from `Config/Spirits` |
| Ready | client -> server | none; asks for the profile again after the client has loaded | 2 s throttle |
| Travel | client -> server | `"home"`, `"town"` or a lantern id | not inside a set piece, lantern relit by you and its land open to you, 4 s cooldown |
| MissionState | server -> client | `{active, contract, runId, title, text, marker, progress, socket, inside}` | display only |
| Fx | server -> client | `{kind, ...}` (hit, swing, dash, hurt, dialogue, reward, board, den, spiritPicker, coin, invite, ping, sound, music, cinematic, burst, shake, toast, fade, power, burn, material, gathered, ready, forged, outfit, enrage, oath, bounties, bounty) | display only |
| Profile | server -> client | rank, reputation, coin, spirit, spiritKind, spiritName, completed, trophies, routes, lanterns, owned, den, saving, swords, sword, outfits, outfit, trail, materials, forging, passes, trial | display only |
| PartyState | server -> client | `{leader, members}` | display only |

Player attributes (server writes, everyone reads): `Area` (`town`, `rain`, `marker`, `warden`, `crypt`, `archive`, `rootvault`), `Health`, `MaxHealth`, `Rank`, `Power` (strength from sword and outfit), `Oath` (0 to 100, fills as blows land),
`LostSpirit` (where your unfound spirit hides). Workspace attribute `LanternNight` holds the event text while it runs.

`hit`, `swing` and `dash` go only to players within 160 studs.

Warded lands: each client builds its own ward walls from its profile (`Config/Ranks`), and the server moves back
anyone found inside a land they have not opened.

Rules: the server decides everything that counts (damage, rewards, unlocks). The client only displays and asks.
