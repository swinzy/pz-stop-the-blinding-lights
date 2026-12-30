# [Bugfix] Stop the Blinding Lights

<p align="center">
  <a href="README.md">English</a> ·
  <a href="README.uk.md">Українська</a>
</p>

<p align="center">
  <img src="preview.png" alt="Stop the Blinding Lights" width="240">
</p>

<p align="center">
  <a href="https://steamcommunity.com/sharedfiles/filedetails/?id=3866308334"><img src="https://img.shields.io/badge/Steam_%E5%88%9B%E6%84%8F%E5%B7%A5%E5%9D%8A-%E8%AE%A2%E9%98%85-2a475e?style=for-the-badge" alt="Steam 创意工坊：订阅"></a>
</p>

## 别的玩家潜行时，火不再弄坏您的画面

Project Zomboid（Build 42.23.0）多人游戏模组。在原版游戏里，如果您和潜行的玩家之间有火，植物、车辆、栅栏和火本身都会闪烁甚至消失。装上这个模组，它们都好好地留在画面里。

## 问题
别的玩家潜行时，游戏每一帧都会检查您能不能看见对方，为此要查看两人连线上每个物体的图像。火没有这种图像，游戏却没有考虑到，于是画到一半就出错，这一帧剩下的内容都不画了。只要这种情况持续，红色的 ERROR 计数就一直涨。隔着火也无法发现潜行的玩家。

只要服务器开着 `SneakModeHideFromOtherPlayers`（默认开启），就会出现这个问题。

## 模组做什么
- 在每一帧绘制之前，给您和潜行玩家之间的火补上一个空的图像，检查就能正常完成。
- 对燃烧的地面、烟和营火都有效，包括您到来之前就有的。
- 火焰、烟和光看起来和原来一样，火照常燃烧、蔓延和熄灭。
- 潜行仍按游戏自己的规则：对方在被您发现之前一直隐藏，现在隔着火也一样。

## 须知
- 模组只在玩家的游戏里运行，但和服务器的其他模组一样，服务器也要装。单人游戏里它什么都不做。
- 没有选项。可以随时添加或移除，它不保存任何东西。
- 这个模组只是绕过游戏本身的一个错误，该错误仍然存在。
- 如果您的服务器只是因为这个错误才设了 `SneakModeHideFromOtherPlayers=false`，现在可以重新打开，改完后重启服务器。

## 测试
`tests/` 里是供 [pz-dev](https://github.com/swinzy/pzdev-cli) 使用的测试，会启动服务器和真实的客户端：`pz-dev test tests/<name>.lua`。
- `with_mod.lua`：潜行的玩家在火、烟、营火（包括重新加载后和重新加入后）和一大片火后面，以及打开地图。出现任何异常都算失败。
- `make_without_mod.sh` 由它生成 `without_mod.lua`，用同样的步骤展示游戏的错误：每种火在 7 秒内约有 300 次异常。
- `game_rules.lua`：中间有没有营火时，发现潜行玩家各需多久；大锤仍然不能拆火；营火可以熄灭；火会蔓延。
- `pictures.lua` 在改动前后给烟和火拍照，供肉眼比较。

测试是在 Linux 上、不用 Steam 进行的。

## 许可证
MIT，图片除外：见 [LICENSE](LICENSE) 和 [LICENSE-ARTWORK.md](LICENSE-ARTWORK.md)。

---

- [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3866308334)
- 创意工坊 ID：`3866308334`
- 模组 ID：`StopTheBlindingLights`
