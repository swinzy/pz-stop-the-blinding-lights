# [Bugfix] Stop the Blinding Lights

<p align="center">
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.uk.md">Українська</a>
</p>

<p align="center">
  <img src="preview.png" alt="Stop the Blinding Lights" width="240">
</p>

<p align="center">
  <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=3866308334"><img src="https://img.shields.io/badge/Steam_Workshop-Subscribe-2a475e?style=for-the-badge" alt="Steam Workshop: Subscribe"></a>
</p>

## Fires no longer break your picture when another player is sneaking

A mod for Project Zomboid (Build 42.23.0) multiplayer. In the game, a fire between you and a sneaking player makes plants, vehicles,
fences and the fire itself flicker away. With this mod they stay.

## The problem
When another player sneaks, the game checks in every frame whether you can see them. For that it looks at the picture of each object on
the line between you. A fire has no such picture: the game does not expect that, fails in the middle of drawing, and leaves out
the rest of the frame. The red ERROR counter goes up as long as this lasts. The sneaking player also can't be spotted across the fire.

This happens on every server with the option `SneakModeHideFromOtherPlayers`, which is on by default.

## What the mod does
- Just before a frame is drawn, it gives the fires between you and a sneaking player an empty picture. The check then works as intended.
- It works for burning ground, smoke and campfires, also for those that were there before you came.
- Flames, smoke and light look the same. Fires burn, spread and go out as before.
- Sneaking still works by the game's own rules: a sneaking player stays hidden until you spot them, now also across a fire.

## Good to know
- It runs in the players' games only, but like every mod of a server, the server needs it too. In single player it does nothing.
- There are no options. You can add or remove it at any time; it saves nothing.
- It works around a bug of the game, which is still there.
- If your server has `SneakModeHideFromOtherPlayers=false` only because of this bug, you can turn it on again. Restart the server afterwards.

## Tests
`tests/` has tests for [pz-dev](https://github.com/swinzy/pzdev-cli), which start a server and real clients:
`pz-dev test tests/<name>.lua`.
- `with_mod.lua`: a sneaking player behind a fire, smoke, a campfire (also loaded again and after joining) and a big fire, and
  the map. Any exception makes it fail.
- `make_without_mod.sh` makes `without_mod.lua` from it, which shows the game's bug with the same steps: about 300 exceptions in
  7 seconds for each kind of fire.
- `game_rules.lua`: how long it takes to spot a sneaking player with and without a campfire between, a sledgehammer still can't
  destroy a fire, a campfire can be put out, and a fire spreads.
- `pictures.lua` takes pictures of smoke and fire before and after the change, to compare by eye.

They ran on Linux without Steam.

## Licence
MIT, except for the pictures: see [LICENSE](LICENSE) and [LICENSE-ARTWORK.md](LICENSE-ARTWORK.md).

---

- [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3866308334)
- Workshop ID: `3866308334`
- Mod ID: `StopTheBlindingLights`
