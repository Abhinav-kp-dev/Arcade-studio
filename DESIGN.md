# LANTERN OATH: Design Doc (ARCADE STUDIO)

Full source: `docs/LANTERN_OATH_GUIDE.md`. Paste this file into Claude and ChatGPT at the start of every session.

## Pitch
Start as an E-rank adventurer with a rescued spirit (Flicker), take guild contracts alone or with friends, and reopen roads that vanished from the world's maps. Where you send your spirit changes the route you can take and how you finish the contract.

## Genre
Anime-style guild adventure / action RPG with a spirit companion. Roblox, Luau, mobile-friendly.

## Core loop
Pick a contract -> read the terrain -> choose a route -> fight or protect an objective -> command your spirit -> return for coin, reputation and a trophy -> upgrade and choose a new job. (5-8 min per contract.)

## Story (Season 1: The Road That Was Erased)
Chapter 1, The Last Lantern (first release):
1. A Light in the Rain: dodge a husk, rescue Flicker, first spirit command, unlock den + trophy.
2. The Missing Marker: reveal a ledge with Flicker or defend a beacon for the long route. Rook takes the other route.
3. Warden of the Old Bridge: fight Orin, Flicker lights lanterns, bridge route unlocks, D-rank trial passed.

Characters: Captain Mira Vale, Rook, Flicker, Warden Orin, Surveyor Nera.

## v1 scope (minimum launch)
One town, two walkable areas, two enemy types, one boss, three contracts, E and D ranks, one sword, one spirit, one den, 1-4 player parties, ~12 players per server test cap.

Systems: Combat, Missions, Spirits, Parties, PlayerData (see `src/server/Services/`).

## Rules we keep
- Server owns mission state, combat results, command validation, rewards. Client does input, animation, effects, UI.
- Rewards are idempotent (one-time claim IDs). Never overwrite a profile after a failed load.
- Monetization is cosmetic only: no stat boosts, bought ranks, paid random rolls.
- Original art for the village, Flicker, guild badge and lantern style. Free assets (Kenney, Quaternius) elsewhere.

## Out of scope for v1
Player-run guilds, A/S ranks, biomes, trading, open PvP, raids, seamless continent.

## Build order
1. First session: baseplate, guild board, placeholder sword, one husk, Flicker placeholder, lantern. Walk out, fight, spirit command, return, one reward.
2. Weeks 1-3: combat feel, companion command, mission state, Old Bridge greybox, touch UI.
3. Weeks 4-5: persistence, rank trial, party basics, den.
4. Weeks 6-8: three contracts, two areas, boss polish, sound, accessibility.
5. Weeks 9-12: fixes, analytics, private beta, optional cosmetic pack.

## Open questions
- Who owns which scripts (see `docs/WORKFLOW.md`)? The guide warns against editing the same scripts in Studio and in Git.
- Which account publishes (Creator Hub > Manage Audience, publishing eligibility)?
