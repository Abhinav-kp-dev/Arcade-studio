# A valley for twelve (built 2026-12-13)

## The idea in one line
The night the lanterns broke, the lantern spirits scattered across the valley. Every new recruit
finds **their own** spirit, gets **their own** home, and helps light the valley again, together.

## Your first 10 minutes on a full server
1. You arrive in Wickrest. Captain Mira hands you the key to an empty cottage. Your name appears on the door.
2. You hear your lost spirit calling in Rainwood. Only you can see it. Other recruits are out looking for theirs.
3. You walk there, fight a few husks on the way, rescue it and name it. It follows you from now on.
4. You bring it home. Your first trophy goes on your wall, where visitors can see it.
5. At the guild board you take a contract, alone or with up to 3 others.
6. A bell rings: **Lantern Night**. Everyone on the server runs back to defend the town together.

## The map (about 1,500 x 1,500 studs; today's town is 280 x 240)

```
                    MARKER HIGHLANDS
                 cliffs, ledges, survey posts
                            |
   RAINWOOD ------------ WICKREST ------------ OLD BRIDGE GORGE ---- FAR SHORE
   rainy forest,       guild, market,          Orin's road           unlocked land
   streams, nests      12 home plots
                            |
                      LANTERN MARSH
                  free roaming, gathering
```

- All of it is shared and walkable. You meet other players out there.
- Town to the edge of a region is about a minute on foot, with a sprint button.
- Each region has a lantern. Once you relight it, you can fast-travel there from home.

## What is shared and what is yours

| Shared by everyone | Just your party (1-4) | Just you |
|---|---|---|
| The whole valley and town | Story set pieces (log collapse, ledge reveal, Orin) | Your cottage and decorations |
| Roaming enemies (everyone who helps gets the reward) | Contract progress | Your spirit and its name |
| Lantern Night event | | Rank, coin, trophies, relit lanterns |

## Homes
- A lane of 12 cottage plots. You are given a free one when you join, and it frees up when you leave.
- Your house is rebuilt from your save: furniture, trophies, name on the door.
- Anyone can walk in and look.

## Spirits (pets)
- Choose one of three when you find it: **Fox, Owl or Hare**.
- All three do the same things, so no choice is stronger. They look and move differently.
- Each player finds their own, so twelve people never queue for one animal.

## Story, same three chapters' beats, retold for many recruits
1. **A Light in the Rain:** follow your spirit's call into Rainwood. The log falls behind your party. Your spirit shows the way back.
2. **The Missing Marker:** climb the Highlands, choose the ledge or the beacon, find the sign the guild erased.
3. **Warden of the Old Bridge:** Orin has seen many recruits. He yields when your spirit lights his lantern: "They came back. All of them." You pass the D-rank trial.

Everyone gets the same ending. Payments stay cosmetic only.

## Ways to play at the same time
- **Contracts:** private to your party, so twelve solo players can all play at once.
- **Out in the wild:** husks, ink blots, herbs and lost letters in every region.
- **Lantern Night:** every 10 minutes, a few minutes of defending the town, scaled to how many are online.

## Build order (each step is playable)
1. **Homes and personal spirits.**
2. **The big valley:** four regions, sprint, relightable lanterns for travel.
3. **Things to do out there:** roaming enemies, gathering, Lantern Night.
4. **Move the story into the valley:** set pieces start where you walk to them instead of at town gates.

## What changes in the code
- **Changed:** `shared/Layout`, `server/World/Town`, `server/World/Arenas`, `Spirits`, `PlayerData`, `Missions`, the three contracts, the HUD.
- **New:** region builders, `Homes`, `Wilds` (roaming enemies and gathering), `Events` (Lantern Night).
- **Removed:** the single shared den hut.

**What differs from this proposal:** spirit names are picked from a list, so no typed text needs
Roblox filtering. Cottages are built from parts so you can walk inside them.

The launch guide kept biomes and a large open map for later releases. This proposal brings them forward,
so it is more work and needs more testing on phones.
