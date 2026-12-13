# LANTERN OATH
## Game design and build guide for ARCADE STUDIO

Working title. Design and platform checks dated 12 December 2026. Production assumptions are one or two developers, Roblox Studio and Luau, existing ChatGPT Plus and Claude Pro subscriptions, and mostly original low-poly art supported by free assets.

## The game in one sentence

Start as an E-rank adventurer with a rescued spirit, take guild contracts alone or with friends, and reopen roads that vanished from the world’s maps.

The guild ranks, anime-style sword techniques and pets are familiar entry points. The distinguishing interaction is that **where you send your spirit changes the route you can take and how you finish the contract**. A shortcut you earn opens exploration or changes a later mission. The den displays evidence of those journeys.

[Solo Hunters](https://www.roblox.com/games/136599248168660/Solo-Hunters) already advertises E-to-S advancement, guilds, swords and rune abilities. [World // Zero](https://www.roblox.com/games/2727067538/World-Zero-Anime-RPG) already has anime-style classes, loot, guilds, and pets that fight alongside players. Preserve the feel of an anime academy and guild adventure through rivalries, training, expressive combat, and squad promotions. Design our own characters, abilities, locations, costumes, lore, music and art.

## Season one story — The Road That Was Erased

Long ago, travellers raised lanterns along the border roads. The lanterns stored memories of safe crossings, making the paths visible even during storms. During the Night of Broken Lanterns, the Guild Council extinguished part of the network to prevent a spreading corruption from reaching the capital. Three remote settlements were left beyond the cutoff. One was written out of the public maps.

You arrive at the village of Wickrest to register as an E-rank recruit. During a routine delivery, you find a foxlike spirit called a Flicker protecting a child's worn lantern. It can see traces where bridges, signs and entire stretches of road used to be. The guild tells you to return the lantern. Your Flicker runs towards the ravine instead.

| Character | What they want | How the player encounters them |
| --- | --- | --- |
| Captain Mira Vale | Keep Wickrest safe and protect recruits from the decision she helped carry out | Assigns the first contract and later teaches the promotion trial |
| Rook | Rank up quickly and prove the official routes are safe | Takes the official trail during the second contract and needs your help when it collapses |
| Flicker | Follow the light it remembers and stay near its chosen adventurer | Becomes your companion after the first patrol |
| Warden Orin | Hold a dangerous crossing closed until the lanterns work again | First boss, then the source of a clue that changes what the guild believes |
| Surveyor Nera | Find who edited the maps | Examines your expedition trophies and unlocks lore fragments |

### Chapter 1 — The Last Lantern (playable first release)

1. **A Light in the Rain.** Learn to dodge a husk, rescue Flicker, and give your first command to reveal the safe return path. Unlock a den and an earned lantern trophy on return.
2. **The Missing Marker.** Follow a marked road to a break. Send Flicker to reveal a close ledge, or defend a guild beacon long enough to cross the longer route. You recover an erased sign bearing the guild's own mark. Rook uses the opposite route and shows up at the end.
3. **Warden of the Old Bridge.** Fight at the bridge. Break Orin’s guard while Flicker lights the first lantern. Players cross to the second anchor and open the old route. Orin puts down his weapon when he recognizes the rescued spirit. You pass the D-rank field trial. The crossing is visible and usable on your next visit. A voice from beyond asks, “Did Wickrest remember us?”

### Future chapters

- **D to C.** Find the erased settlement. Its people still maintain their half of the network and distrust the guild. Take a rescue job and then a survey expedition. The C trial tests both route choice and combat.
- **C to B.** Recover records showing the Council knowingly left three towns behind. Rook wants to publish the records and Mira wants to repair an escape corridor first. Give the player an order-of-operations choice within one shared ending. Two entirely separate campaigns would multiply mission work.
- **B to A.** Breaking every seal would also reopen a path for the corruption. Restore the interlocking crossings in stages and protect a settlement that the main guild has refused to aid.
- **A to S.** Earn mastery in rescue, exploration and combat. Unite the towns for one coordinated expedition and choose a visible oath that reflects the missions you favoured. Keep the same campaign ending for every player.

Story scenes can be short exchanges at the guild board, on the trail or before a fight. Each chapter ends with a change the player can see and a question the next chapter answers.

## What players actually do

**Pick a contract → read the terrain → choose a route → fight or protect an objective → command your spirit → return for coin, reputation and a trophy → upgrade and choose a new job.**

Aim for 5–8 minutes for a normal contract, more for a promotion. A complete mission gives a specific reward and progress toward its promotion. Include several mission types so progress comes from learning objectives as well as combat.

| Mission type | Objective | What varies |
| --- | --- | --- |
| Scout | Find a missing road marker and report its location | Which ledge holds the clue, fog, one optional stash |
| Rescue | Reach a stranded traveller and secure their extraction | Two start locations and which trail is blocked |
| Defend | Keep a lantern lit through short enemy waves | Attack direction and which anchor fails |
| Promotion trial | Demonstrate the spirit command and the combat mechanic | Stable rules and clear attack tells so rank reflects mastery |

For repeatable board missions, rotate two or three marked spawn points and add one predictable condition per run. An author can make several variants from one mission definition. Mark optional objectives clearly. Present a next chapter tease when it exists. Players can bank rewards between contracts and play on their own schedules.

### Example encounter — Old Bridge

At full strength Orin uses a clearly telegraphed sweep and a slower overhead strike. A dodge creates a punish window. Sword hits build stagger. When Orin staggers, the first lantern socket becomes safe to approach.

A player commands Flicker to hold light at that socket. The next platform appears while the boss starts a second pattern. Solo players can move immediately because the spirit maintains its command. In parties, a friend can clear the route while another distracts Orin. At the far socket, any player can seal the crossing. A downed player can rejoin at the latest checkpoint, while the team retains completed anchors. Finishing the trial persists the bridge unlock and a cosmetic trophy.

Make this encounter understandable without dialogue. Use charge animation, shape and sound in addition to colour. Reserve the large visual flare for the bridge reveal. Keep regular sword effects short so players can see boss tells.

## Progression, parties and pets

| System | What it means | First playable scope |
| --- | --- | --- |
| Personal rank | What the Guild trusts you to do. Earn reputation, then pass a distinct trial | E and D. Show the path to C on the board |
| Coin | Pay for normal equipment and furniture from play | One earnable currency, a handful of useful coin purchases |
| Sword and techniques | A loadout changes how you tackle an encounter | One sword rig, a light combo, dodge, and two moves. Reed Step repositions and Ash Arc rewards a stagger |
| Party | A temporary expedition group | Same-server invite and leave, 1–4 players, pings for Follow, Danger and Light Here |
| Guild | The NPC adventurer organisation through which every recruit ranks up | One public guild hall and mission board. Player-run guilds and shared halls are a later expansion |
| Spirit bond | The pet learns active utility through travelling with you | One freely rescued spirit. Reveal is available immediately. Hold Light is taught during the chapter and required in the promotion trial |
| Den | A pet home and scrapbook of routes opened | One small room, preset furniture sockets, earned trophies and 5 starter decorations |

Use weapon unlocks to add choices over time. A later heavy sword could build stagger faster while a light blade recovers faster. Make each functional family earnable. Treat pets as companions with utility rather than stacking damage multipliers. Alternate species later can provide flavour such as different animations for the same utility. Keep pet needs optional and friendly. Pets do not lose bond or require feeding while a player is offline.

After alpha, add player guilds with a small roster, leader/member roles, a group banner, and contribution from completed contracts. Keep guild reputation separate from personal rank. Build roster and contribution persistence before supporting shared halls or cross-server rankings.

Scale enemy health and threats by party size at mission start. Start with 1.0×, 1.45×, 1.85× and 2.2× health for one through four players. These are tuning guesses. Test clear times with real players. Close the roster when the encounter starts, allow reconnects to eligible runs, and handle all players leaving. Use defined objectives and participation for rewards so every eligible party member can earn their own coin and reputation.

## Robux shop — visible identity and creative options

> **Changed 13 December 2026:** the ten Elemental and Legendary swords can also be bought with
> Robux as a shortcut past forging (see [SWORDS.md](SWORDS.md)). Each can still be earned by
> playing. The rest of this section, including "no stat boosts", predates that.

Give rank the visible prestige of guild badges, trophy displays and proof of completed expeditions. Sell visual flair that fits those achievements. A player can buy the look of a powerful sword technique, while the hitbox, cooldown, damage and stagger stay identical. Every paid item in this table is a direct purchase with a preview and a clear description. Robux prices below are illustrative hypotheses for a future beta.

| Offer | Example price to test | Why players might choose it | Where players see it |
| --- | ---: | --- | --- |
| Spirit outfit | 79 Robux | Their chosen travelling companion looks personal | Town, missions and den |
| Technique appearance | 129 Robux | Their favourite move looks like a signature power | Combat and party runs |
| Den theme | 199 Robux | They can host friends in a different version of their room | Preview and den visits |
| Matching outfit bundle | 299 Robux | Adventurer, sword and spirit share one style | Town, contracts and screenshots |
| Extra cosmetic presets, later | Price after usage is proven | Switch saved appearances between adventures | Wardrobe, with free baseline presets |

The first store shelf can use one style with shared art, such as Moon Lantern. Offer a spirit scarf, a sword-trail variant and a den lamp separately or as a themed bundle. Show prices and included items plainly and preserve a strong free cosmetic path through trials. Avoid overlapping purchases in the first implementation, or clearly handle owned items before offering an overlapping bundle. No stat boosts, bought ranks, paid random rolls or prompts after defeat. Early revenue should be measured from actual orders, with no conversion projection assumed.

For an initial paid prototype, one-time passes suit a permanent named pack. Follow official server ownership checks. If repeatable purchases are ever added, use Roblox’s documented receipt handling and durably record the receipt and grant so retries cannot duplicate rewards. Purchase eligibility depends on the experience’s publication state. See [Passes](https://create.roblox.com/docs/production/monetization/passes), [Developer products](https://create.roblox.com/docs/production/monetization/developer-products) and [Player data and purchasing](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing).

## What to build with your current budget

Roblox Studio is free. Use its part builder, Terrain Editor, Animation Editor, multiplayer testing tools and device emulator. Use native saving and analytics. ChatGPT Plus and Claude Pro can help write and review project code, dialogue, content definitions and test cases. The game does not call either service, and no AI API budget is needed. Their chat plans are separate from Roblox publishing eligibility.

Use a handcrafted open region with a town and two field areas linked on foot. A separate small expedition arena within the same place can isolate each party's encounter. For an early prototype, allow one active trial in the arena per server, or allocate separate arena copies inside the place once demand requires parallel runs. Keep the town and roads shared, and implement the restored bridge as a server-checked route unlock with interaction on both ends. Avoid per-player collision states on shared geometry. A player without the unlock may still join an eligible party's run through its expedition entrance.

| Free starting point | Use |
| --- | --- |
| [Roblox Studio Village template](https://create.roblox.com/docs/resources/templates) | Editable starter village objects for the greybox |
| [Kenney Fantasy Town Kit](https://kenney.nl/assets/fantasy-town-kit) and [Nature Kit](https://kenney.nl/assets/nature-kit) | CC0 town buildings, trees and rocks |
| [Quaternius Ultimate Monsters](https://quaternius.com/packs/ultimatemonsters.html) | CC0 animated enemy meshes to evaluate as placeholders |
| [Kenney Interface Sounds](https://kenney.nl/assets/interface-sounds) | CC0 UI and interaction cues |
| [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | Optional Apache-2.0 Luau module for session locking and player saves |
| [Studio Importer](https://create.roblox.com/docs/studio/importer) | Import candidate meshes and check scale, collisions and rigs |

No imported assets were tested for this guide. Design the village silhouette, Flicker, guild badge and lantern style yourselves. Recognisable art in those four places matters more than unique models for every barrel and tree.

As of 12 December 2026, Roblox Studio creation is free. Roblox’s current all-ages release requirements include account verification, two-factor authentication, a content rating and an evaluation, plus a qualifying Roblox subscription or refundable publishing fee. Roblox Support lists a standard refundable fee of 1,000 Robux and a separate expedited option. Ages 16+ and Trusted Friends have a separate release tier with no publishing fee or subscription requirement and its own eligibility rules. Check Creator Hub’s Manage Audience screen for the account that will own the game before planning public access. [Studio](https://create.roblox.com/docs/studio), [Publishing guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places), [Roblox Support](https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox).

## Development order and acceptance checks

These are project estimates, not deadlines. Allow roughly 2–3 weeks for the single-mission prototype and 8–12 weeks total for a tested first chapter if one or two people already know some Studio/Luau and can work consistently. Allow longer if the team is learning Studio from scratch. Treat the first milestone as proof of the interaction.

| Stage | Build | Done when |
| --- | --- | --- |
| First session | Baseplate, guild board, placeholder sword, one husk, Flicker placeholder, lantern model | Walk out from the guild, fight, use a spirit command, return and see one reward |
| Weeks 1–3 | Combat feel, companion command, mission state, Old Bridge greybox and touch UI | A new player can complete the full round solo and with one friend |
| Weeks 4–5 | Persistence, rank trial, party basics, one den with sockets | Rejoining restores rank, coin, spirit, trophy and route unlock. Closing a run never grants the same reward twice |
| Weeks 6–8 | Three contracts, two field areas, final boss art pass, sound and accessibility polish | Testers can read tells and complete the chapter on a real phone. Each mission gives a different decision |
| Weeks 9–12 | Fixes, analytics, previews, optional one-time cosmetic pack and private beta | Save failures, disconnects, touch controls and purchase ownership checks pass |

**Minimum launch scope:** one town, two walkable areas, two enemy types, one boss, three contracts, E and D ranks, one sword, one spirit, one den, 1–4 player parties. Use about a dozen players per server as an initial test cap and revise after measuring. Plan a private prototype before attempting a public release. Add player-run guilds, A/S ranks, biomes, trading, open PvP, raids and a seamless continent in separate releases once the chapter earns repeat play.

### Implementation in Roblox Studio

- Place shared configuration and RemoteEvents in ReplicatedStorage. Keep full reward and combat rules on the server. Clients handle inputs, animation feedback, visual effects, menus and pings.
- Start with a small set of modules named Combat, Missions, Spirits, Parties and PlayerData. Store contracts as data with ordered objectives and rewards. Track runtime progress by server-assigned run ID. Start with one common sequence such as accept, reach, fight, light, return, claim.
- A spirit command must check the sender, current run, valid nearby socket and objective state. The server owns the transition. Use a scripted pet movement path or a follow offset first. The spirit animation can run client-side while the server owns every gameplay outcome.
- Validate ability identity, cooldown, target distance, line of sight and the character's state server-side. Grant rewards on the server. Keep an idempotent record for one-time claims. If saving a completed run, store the completion ID and rewards together in the same player-profile update. Handle a failed profile load explicitly so it cannot overwrite existing progress.
- Save one versioned profile per user with rank, reputation, coin, equipment, spirit bond, unlocked routes, story checkpoint, den slot item IDs, and cosmetics. Keep current encounters in memory. Use a separate test experience or store for persistence tests.
- Use authored enemy patrol points first. Add more complex pathfinding only if blocked paths or enemy encounters need it. Keep large effect emitters capped. Check streamed world objects by logical IDs and avoid depending on all distant parts being present on the client.
- Use Studio Server & Clients to test a party and check that clients see consistent outcomes. Also test on Android. Test joining, leaving, owner disconnect, duplicate claim attempts, a solo reset mid-boss, saving after promotion and a returning player with preexisting data.
- Use one source of truth for scripts. Team Create is the least setup if collaborators have access. Keep dated .rbxl backups. Add Git/Rojo if the team already wants code review and can maintain the workflow. Avoid editing the same scripts in Studio and an external source tree without an agreed ownership model.

Official references: [Client/server validation](https://create.roblox.com/docs/scripting/security/client-server-boundary), [Data stores](https://create.roblox.com/docs/cloud-services/data-stores), [Testing modes](https://create.roblox.com/docs/studio/testing-modes), [Collaboration](https://create.roblox.com/docs/projects/collaboration), [Streaming](https://create.roblox.com/docs/workspace/streaming).

### How to use both AI subscriptions

Give one assistant the implementation and the other the review for a given feature. Share the same current file contents, hierarchy and acceptance checks. Keep one person responsible for merging changes and running Studio. Switch assistants as usage limits require. AI output needs a Studio run before it is counted as complete.

For the first coding task, use this brief:

> Build only the Old Bridge prototype in Roblox Studio with Luau. One E-rank player accepts the contract from a ProximityPrompt, fights one placeholder enemy, commands Flicker at a nearby lantern, and crosses an unlocked route back to claim one reward. Use BaseParts and native UI. Keep the server in charge of mission state, command validation and reward granting. Give the Explorer tree, file names, complete contents and a manual two-client test. Use no external API or DataStore in this first pass. The next iteration will add saves and party scaling.

Give the reviewing assistant the output and ask it to check duplicate rewards, simultaneous interactions, a client leaving mid-run, invalid targets, and whether the setup steps actually give the scripts every object they reference. Then open the Studio Output panel and verify the happy path and one failure case.

## How to tell whether the idea is working

Watch a small group of new players attempt the first chapter. Ask them afterwards which route they chose and why they would take a second contract. Look at whether they equip a trophy, invite a friend, or voluntarily replay a differently configured mission. Show three fully pictured product previews at a stated Robux price before committing to a shop. Ask people to choose which one they would consider buying and why. Treat that as preference feedback. Real purchases, after stable playtests and publishing checks, provide conversion evidence.

Track spawn, contract accept, first meaningful hit, pet command, bridge opened, reward claimed and next contract started. Use Roblox’s onboarding analytics for the public beta. A clean funnel is more informative than guessing how many players will spend. [Roblox funnel events](https://create.roblox.com/docs/production/analytics/funnel-events).

The first trailer moment is the little spirit lighting the lantern and a missing bridge drawing itself back into the world while the party runs towards it. The first development task is to make that moment playable.

