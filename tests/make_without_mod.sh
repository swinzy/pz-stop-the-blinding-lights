#!/bin/bash
# Makes without_mod.lua, which runs the steps of with_mod.lua without the mod, to show the bug of the game.
cd "$(dirname "$0")" || exit 1
sed -e 's/^local WITH_MOD = true$/local WITH_MOD = false/' -e 's/^\tmods = .*$/\tmods = {},/' with_mod.lua > without_mod.lua
