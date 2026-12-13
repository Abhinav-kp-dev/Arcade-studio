# Lantern Oath

Chapter 1, *The Last Lantern*: three contracts, the Warden Orin boss, three dungeons, ranks E to B,
lands that open as your rank rises, five spirit pets, a den, parties and saving. The models,
animation, effects and UI are built by the scripts, so everything is in this repo (the forest tree
meshes are uploaded from `tools/trees`). See `docs/TESTING.md` for what has been tested.

| Want to change | File |
|---|---|
| Creature and character models, animation | `src/client/Visuals/Rigs.luau`, `src/client/Controllers/ActorController.luau` |
| Dungeon monsters and bosses; the five pets | `src/client/Visuals/Monsters.luau`, `src/client/Visuals/Pets.luau` |
| Lantern Gardens: the park, fishing and wish lanterns ([docs/GARDENS.md](docs/GARDENS.md)) | `src/server/World/Gardens.luau`, `src/shared/Config/Fishing.luau` |
| One-off gifts to particular accounts (rank, coin, materials) | `src/server/Grants.luau` |
| Dungeon maps: price, search circle and clue ([docs/DUNGEONS.md](docs/DUNGEONS.md)) | `src/shared/Config/Maps.luau` |
| Ranks, what each needs, and which lands stay warded ([docs/DUNGEONS.md](docs/DUNGEONS.md)) | `src/shared/Config/Ranks.luau` |
| Dungeon rewards and words; monster health, damage and attacks | `src/shared/Config/Contracts.luau`, `src/shared/Config/Balance.luau` |
| Dungeon rooms; their doors out in the world | `src/server/World/Dungeons.luau`, `src/server/World/Landmarks.luau` |
| Town | `src/server/World/Town.luau` |
| The regions around town, north heights and drowned south | `src/server/World/Valley.luau` |
| Player cottages and furniture | `src/server/World/Plots.luau` |
| The cottage itself (every plot gets the same one) | `src/server/World/Cottage.luau` |
| The two training grounds | `src/server/World/Training.luau` |
| Stones, beams and slates shared by cottages and shops | `src/server/World/Craft.luau` |
| Walk-in guild hall | `src/server/World/Guild.luau` |
| Shared building pieces | `src/server/World/Build.luau` |
| Pet houses | `src/server/World/PetHouse.luau` |
| Creature ground and obstacle steering | `src/server/Services/Footing.luau` |
| Forest tree generator (upload its files, then set the mesh ids in `Config/Models.luau`) | `tools/make_trees.py` |
| Pet sculpting in Blender (upload its files, then run `tools/write_pet_models.py`, which writes `Config/PetModels.luau`) | `tools/make_pets.py` |
| Shop buildings | `src/server/World/Market.luau` |
| Shop prices | `src/shared/Config/Shop.luau`, `src/server/Services/Shops.luau` |
| The fifteen swords, their powers and recipes ([docs/SWORDS.md](docs/SWORDS.md)) | `src/shared/Config/Swords.luau` |
| Sword models, swing moves | `src/shared/SwordModels.luau`, `src/client/Visuals/Swings.luau` |
| Forging, Robux passes, the training racks | `src/server/Services/Forge.luau`, `src/client/UI/Forge.luau` |
| Pets | `src/server/Services/Spirits.luau`, `src/shared/Config/Spirits.luau` |
| Roaming enemies, gathering, Lantern Night | `src/server/Services/Wilds.luau` |
| Mission areas | `src/server/World/Arenas.luau` |
| Lighting, spawns, travel | `src/server/Services/WorldService.luau` |
| Story steps and dialogue | `src/server/Contracts/` |
| Numbers (damage, health, rewards, prices) | `src/shared/Config/` |
| HUD | `src/client/Controllers/UIController.luau`, `src/client/UI/` |

## Structure
```
default.project.json   Rojo config (maps folders to Roblox services)
src/server/            -> ServerScriptService.Server
src/client/            -> StarterPlayer.StarterPlayerScripts.Client
src/shared/            -> ReplicatedStorage.Shared
docs/                  Notes, prompts, decisions
assets/                Icons, thumbnails, reference art (not synced to Roblox)
DESIGN.md              Game design doc
```

## First-time setup
1. Install Rojo: https://rojo.space/docs/v7/getting-started/installation/ (VS Code extension + Studio plugin).
2. Open this folder in VS Code, run **Rojo: Open Menu -> Start server**.
3. In Studio, open the Rojo plugin and click **Connect**.

## Team workflow
- Code lives here (Git). Maps, models and UI layout are built in Studio via Team Create.
- Never commit to `main` directly: use branches like `feature/shop`, open a PR, review, merge.
- One person publishes to Roblox per day.
- Server must validate everything the client sends (RemoteEvents). Never trust the client.

## Ownership
| Area | Owner |
|---|---|
| Scripts (`src/`) | Claude side |
| Maps / models / UI layout (Studio) | ChatGPT side |
| `DESIGN.md`, item and balance data | ChatGPT side |
