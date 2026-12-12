# Team workflow

| Area | Owner |
|---|---|
| `src/server/`, DataStores, game rules | Backend |
| `src/client/`, UI, input, effects, Studio ScreenGuis, maps/models | Frontend |
| `src/shared/`, `docs/REMOTES.md` | Both: agree first |

Git
1. `git pull`
2. `git checkout -b feature/<name>`
3. Commit small, push, open a PR, the other person reviews, merge to `main`.

Studio-built content (maps, models, ScreenGuis) lives in the place via Team Create, not in Git.
One person publishes to Roblox per day.
