# Remote contract (frontend <-> backend)

Agree on a remote HERE before either side builds against it. Then add its name to `NAMES` in `src/shared/Remotes.luau`.

| Name | Direction | Payload | Server validates | Owner |
|---|---|---|---|---|
| Ping | client -> server | none | n/a (example) | both |

Rules
- The server decides everything that counts (currency, damage, rewards). The client only displays.
- Never trust client arguments: check types, ranges, cooldowns, and ownership.
