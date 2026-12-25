# Noob, Noob, GUEST !

An original retro (2006-2008 style) Roblox party game. Your team of little noob
peeps faces a team of Guests across the arena. Draw shapes to launch abilities
(classic bombs, retro zombies, old-school gears) to the other side.

Built with [Rojo](https://rojo.space).

## First-time setup (Windows)

1. Install Rokit: see https://github.com/rojo-rbx/rokit (one PowerShell line on that page).
2. In this folder, run `rokit install` (installs Rojo, Wally, Selene, StyLua at pinned versions).
3. In Roblox Studio, install the Rojo plugin: run `rojo plugin install`.

## Every session

1. Open your place in Studio.
2. In this folder, run `rojo serve`.
3. In Studio, open the Rojo plugin and press Connect.

Rojo only manages the scripts and Lighting listed in `default.project.json`.
Your baseplate, hats and other models stay in the place file as they are.

## How to play (current prototype)

Press Play in Studio. You watch the arena from behind your noob peeps (blue
side). Draw a shape anywhere on screen; the ability lands where the middle of
your shape points on the arena.

| Shape | Ability | Ink |
| --- | --- | --- |
| Line | Brick Wall on your side | 30 |
| Circle | Classic Bomb | 25 |
| Triangle | Retro Zombie | 40 |
| Zigzag | Rocket Volley | 45 |

- Mouse: hold the left button and draw.
- Touch: draw with one finger.
- Controller: hold R2 and steer the cursor with the left stick.

Knock out every Guest peep to win. Tuning lives in `src/shared/Config.luau`
and `src/shared/Abilities.luau`.

## Hats, coins and crates

1. In Studio, make a Folder named `Hats` inside **ReplicatedStorage**.
2. Move your hat Accessories into it.
3. On each hat, add a string attribute `Rarity`: `Common`, `Rare`, `Epic` or `Legendary`.
4. On the Premium hat, add a boolean attribute `Premium` = true. It never drops
   from crates; Premium players can always wear it.

Winning gives 25 coins (5 for a loss), doubled for Premium. A crate costs 100
coins and gives a random hat; duplicates refund half. Your equipped hat shows on
your noob peeps.

Saving needs a published place with **Game Settings › Security › Enable Studio
Access to API Services** turned on. Without it, Studio uses a temporary
profile that is not saved.

## Retro look

- Put your arena in a Model or Folder named `Map` in Workspace, or tag parts
  `Retro`, and they get plastic material with studs and inlets on play.
- Colours, fonts and UI style live in `src/shared/RetroStyle.luau`.

## Structure

- `src/shared` → ReplicatedStorage/Shared — types, config, retro style
- `src/server` → ServerScriptService/Server — authoritative game systems
- `src/client` → StarterPlayerScripts/Client — input, drawing, UI

## Checks

- Format: `stylua src`
- Lint: `selene src`
