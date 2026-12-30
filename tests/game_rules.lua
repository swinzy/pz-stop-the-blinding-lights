-- With the mod: sneaking players are spotted by the game's own rules, a sledgehammer cannot destroy a fire, a campfire
-- can be put out, and fires that spread are fixed too.
local X, Y = 10690.5, 9366.5 -- open ground near Muldraugh
local DISTANCE = 8
local MIDDLE = X + DISTANCE / 2
local ROUNDS = 8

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

-- How long until the sneaking player is spotted, looking 90 degrees past them. Looks away before each round.
local function measure(name)
	return { on = "client1", name = name, timeout = 240, exceptions = "fail",
		wait = function(t)
			local me, other, now, data = getPlayer(), findOther(), getTimestampMs(), t.data
			if not other or not other:isSneaking() then return false end
			data.times = data.times or {}
			data.start = data.start or now
			local dx = other:getX() - me:getX()
			if not data.turned then
				me:faceLocation(me:getX() - dx, me:getY())
				if now - data.start > 4000 and other:getAlpha(0) == 0 then data.turned = now end
				return false
			end
			me:faceLocation(me:getX(), me:getY() + dx)
			if other:getTargetAlpha(0) == 0 and now - data.turned < 20000 then return false end
			table.insert(data.times, now - data.turned)
			data.turned, data.start = nil, now
			return #data.times == ROUNDS
		end,
		check = function(t)
			local sum, fire = 0, findFire()
			for _, time in ipairs(t.data.times) do sum = sum + time end
			return { times = t.data.times, average = sum / ROUNDS, hasSprite = fire ~= nil and fire:getSprite() ~= nil }
		end }
end

-- Zombies would kill the players during the test, and the windows cover the fire in the pictures.
local function prepare(on)
	return { on = on, name = "no zombies, no windows " .. on, run = function()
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
		measure("spotted with nothing between"),
		{ on = "server", name = "light a campfire", run = function()
			local campfire = SCampfireSystem.instance:addCampfire(getMiddle())
			campfire:setFuel(300)
			campfire:lightFire()
		end },
		seeFire("the campfire is there"),
		measure("spotted across a campfire"),
		{ on = "client1", name = "sledgehammer", run = function(t)
			local fire = findFire()
			local cursor = setmetatable({ player = 0 }, { __index = ISDestroyCursor })
			t.ok(fire:getSprite(), "the fire has no sprite")
			t.ok(not cursor:canDestroy(fire), "a sledgehammer can destroy the fire")
			-- Shows that the name of the sprite is what prevents it.
			local sprite, other = fire:getSprite(), IsoSprite.new()
			fire:setSprite(other)
			local canDestroyOther = cursor:canDestroy(fire)
			fire:setSprite(sprite)
			t.ok(canDestroyOther, "the check would not notice")
		end },
		{ on = "server", name = "put the campfire out", run = function()
			SCampfireSystem.instance:getLuaObjectOnSquare(getMiddle()):putOut()
		end },
		seeNoFire("the campfire is out"),
		{ on = "server", name = "a fire spreads", run = function()
			IsoFireManager.StartFire(getCell(), getMiddle(), true, 1000, 2900)
			local fire = findFire()
			for _ = 1, 10 do fire:Spread() end
			return { fires = IsoFireManager.FireStack and IsoFireManager.FireStack:size() }
		end },
		seeFire("the spreading fire is there"),
		{ on = "client1", name = "across the spreading fire", timeout = 30, exceptions = "fail",
			wait = function(t)
				local isTowards, other = wait(t, 4000), findOther()
				getPlayer():faceLocation(isTowards and other:getX() or 2 * X - other:getX(), Y)
				return wait(t, 8000)
			end,
			check = function(t)
				local fires, sprites = 0, 0
				for x = X - 10, X + 18 do
					for y = Y - 10, Y + 10 do
						local square = getCell():getGridSquare(x, y, 0)
						local fire = square and square:getFire()
						if fire then
							fires = fires + 1
							if fire:getSprite() then sprites = sprites + 1 end
						end
					end
				end
				t.ok(fires > 1, "the fire did not spread")
				return { fires = fires, sprites = sprites }
			end },
	},
}
