-- A sneaking player behind a fire: all kinds of fire, with the mod. The exceptions come from the game's drawing code.
-- without_mod.lua has the same steps without the mod; make it with make_without_mod.sh.
local X, Y = 10690.5, 9366.5 -- open ground near Muldraugh
local DISTANCE = 8
local MIDDLE = X + DISTANCE / 2
local WITH_MOD = true
local EXCEPTIONS = WITH_MOD and "fail" or nil

local function moveTo(x, y)
	local player = getPlayer()
	player:setX(x) player:setY(y) player:setZ(0)
	player:setLastX(x) player:setLastY(y) player:setLastZ(0)
end

local function findOther()
	local players = getOnlinePlayers()
	for i = 0, players:size() - 1 do
		if players:get(i) ~= getPlayer() then return players:get(i) end
	end
end

local function getMiddle() return getCell():getGridSquare(MIDDLE, Y, 0) end

local function findFire()
	local square = getMiddle()
	if not square then return nil end
	local objects = square:getObjects()
	for i = 0, objects:size() - 1 do
		if instanceof(objects:get(i), "IsoFire") then return objects:get(i) end
	end
end

local function wait(t, milliseconds)
	t.data.since = t.data.since or getTimestampMs()
	return getTimestampMs() - t.data.since > milliseconds
end

-- Looks away from the other player until they have faded, then at them for three seconds.
local function look(name)
	return { on = "client1", name = name, timeout = 60, exceptions = EXCEPTIONS,
		wait = function(t)
			local me, other = getPlayer(), findOther()
			if not other or not other:isSneaking() then return false end
			local now, data = getTimestampMs(), t.data
			data.start = data.start or now
			local isTowards = now - data.start > 4000
			me:faceLocation(isTowards and other:getX() or 2 * me:getX() - other:getX(), other:getY())
			if not isTowards then data.alphaAway = other:getAlpha(0) end
			if now - data.start > 5500 and not data.isPictured then
				data.isPictured = true
				takeScreenshot(name:gsub(" ", "_") .. ".png")
			end
			return now - data.start > 7000
		end,
		check = function(t)
			local me, other, fire = getPlayer(), findOther(), findFire()
			t.near(me:getX(), X, 1, "client1 did not stay in its place")
			t.near(other:getX(), X + DISTANCE, 1, "client2 did not stay in its place")
			return { alphaAway = t.data.alphaAway, alphaNow = other:getAlpha(0), hasFire = fire ~= nil,
				hasSprite = fire ~= nil and fire:getSprite() ~= nil, isPermanent = fire ~= nil and fire:isPermanent(), fps = getAverageFPS() }
		end }
end

-- Zombies would kill the players during the test, and the windows cover the fire in the pictures.
local function prepare(on, name)
	return { on = on, name = name or "no zombies, no windows " .. on, run = function()
		Events.OnTick.Add(function()
			local zombies = getCell():getZombieList()
			for i = zombies:size() - 1, 0, -1 do
				local zombie = zombies:get(i)
				zombie:removeFromWorld()
				zombie:removeFromSquare()
			end
		end)
		ISUIHandler.setVisibleAllUI(false)
	end }
end

local function seeFire(name)
	return { on = "client1", name = name, timeout = 20, wait = function(t) return findFire() and wait(t, 1000) end }
end

local function seeNoFire(name)
	return { on = "client1", name = name, timeout = 20, wait = function() return getMiddle() and not findFire() end }
end

local function sneak(name, isSneaking)
	return { on = "client2", name = name, run = function() getPlayer():setSneaking(isSneaking) end,
		wait = function(t) return getPlayer():isSneaking() == isSneaking and wait(t, 1500) end }
end

local function putOut(name)
	return { on = "client1", name = name, run = function() getMiddle():transmitStopFire() getMiddle():stopFire() end }
end

return {
	clients = 2,
	mods = { "../Contents/mods/StopTheBlindingLights" },
	steps = {
		{ on = "server", name = "allow teleporting", run = function() getServerOptions():changeOption("AntiCheatSpeed", "4") end },
		{ on = "client1", name = "client1 in place", run = function() moveTo(X, Y) end,
			wait = function() return getPlayer():getCurrentSquare() end },
		{ on = "client2", name = "client2 in place", run = function() moveTo(X + DISTANCE, Y) end,
			wait = function() return getPlayer():getCurrentSquare() end },
		{ on = "server", name = "server sees both there", timeout = 30,
			wait = function()
				local players = getOnlinePlayers()
				for i = 0, players:size() - 1 do
					if math.abs(players:get(i):getX() - X) > DISTANCE + 1 then return false end
				end
				return players:size() == 2 and getMiddle()
			end },
		{ on = "client1", name = "client1 is no admin", run = function(t)
			t.ok(not isAdmin(), "client1 is an admin")
			return { hide = getServerOptions():getBoolean("SneakModeHideFromOtherPlayers"), accessLevel = getAccessLevel() }
		end },
		prepare("client1"),
		prepare("client2"),
		sneak("client2 sneaks", true),
		look("nothing between"),

		-- The first picture of the fire is without a sprite, because nobody sneaks. Later pictures can be compared with it.
		sneak("client2 stands", false),
		{ on = "server", name = "light a fire", run = function() IsoFireManager.StartFire(getCell(), getMiddle(), true, 100, 2900) end },
		seeFire("the fire is there"),
		{ on = "client1", name = "fire nobody sneaks", exceptions = "fail",
			run = function() takeScreenshot("fire_nobody_sneaks.png") end, wait = function(t) return wait(t, 1000) end,
			check = function() return { hasSprite = findFire():getSprite() ~= nil } end },
		sneak("client2 sneaks again", true),
		look("ordinary fire"),

		{ on = "client1", name = "map opens", exceptions = EXCEPTIONS, timeout = 40,
			run = function() ISUIHandler.setVisibleAllUI(true) ISWorldMap.ShowWorldMap(0) end,
			wait = function(t)
				local other = findOther()
				local isTowards = wait(t, 4000)
				getPlayer():faceLocation(isTowards and other:getX() or 2 * X - other:getX(), other:getY())
				return wait(t, 7000)
			end,
			check = function(t)
				local isVisible = ISWorldMap_instance ~= nil and ISWorldMap_instance:isVisible()
				ISWorldMap.HideWorldMap(0)
				ISUIHandler.setVisibleAllUI(false)
				t.ok(isVisible, "the map was not open")
			end },

		putOut("put the fire out"),
		seeNoFire("the fire is out"),
		{ on = "server", name = "make smoke", run = function() getMiddle():getProperties():unset(IsoFlagType.smoke)
			IsoFireManager.StartSmoke(getCell(), getMiddle(), true, 100, 2900) end },
		seeFire("the smoke is there"),
		look("smoke"),
		putOut("stop the smoke"),
		seeNoFire("the smoke is gone"),

		{ on = "server", name = "light a campfire", run = function()
			local campfire = SCampfireSystem.instance:addCampfire(getMiddle())
			campfire:setFuel(300)
			campfire:lightFire()
		end },
		seeFire("the campfire is there"),
		look("campfire"),

		-- The chunk with the campfire is loaded again: far away and back, then a new start of the game.
		{ on = "client1", name = "client1 goes away", timeout = 60, run = function() moveTo(X - 400, Y) end,
			wait = function(t) return not getMiddle() and getPlayer():getCurrentSquare() and wait(t, 3000) end },
		{ on = "client1", name = "client1 is back", timeout = 60, run = function() moveTo(X, Y) end,
			wait = function(t) return findFire() and findOther() and wait(t, 3000) end },
		look("campfire loaded again"),
		{ on = "client1", name = "client1 leaves", action = "stop" },
		{ on = "client1", name = "client1 joins", action = "start" },
		prepare("client1", "no zombies, no windows after joining"),
		{ on = "client1", name = "client1 in place again", timeout = 60, run = function() moveTo(X, Y) end,
			wait = function(t) return findFire() and findOther() and wait(t, 3000) end },
		look("campfire after joining"),

		-- A big fire, all over the ground between the players.
		{ on = "server", name = "light a big fire", run = function()
			local count = 0
			for x = X + 2, X + DISTANCE - 2 do
				for y = Y - 4, Y + 4 do
					local square = getCell():getGridSquare(x, y, 0)
					if square then
						IsoFireManager.StartFire(getCell(), square, true, 100, 2900)
						count = count + 1
					end
				end
			end
			return count
		end },
		{ on = "client1", name = "the big fire burns", timeout = 20, wait = function(t) return wait(t, 3000) end },
		look("big fire"),
	},
}
