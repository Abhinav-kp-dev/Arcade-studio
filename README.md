# Roblox Game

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
