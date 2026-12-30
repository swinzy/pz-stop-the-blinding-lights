-- Pictures of a fire and of smoke before and after they get the empty sprite, to compare by eye (run with --keep).
-- The mod is there, but does nothing with a single player, so the test sets the same kind of sprite itself.
local X, Y = 10690.5, 9366.5 -- open ground near Muldraugh

local function getPlace() return getCell():getGridSquare(X + 2, Y, 0) end

local function wait(t, milliseconds)
	t.data.since = t.data.since or getTimestampMs()
	return getTimestampMs() - t.data.since > milliseconds
end

local function picture(name, hasSprite)
	return { on = "client1", name = name, exceptions = "fail",
		run = function(t)
			local fire = getPlace():getFire()
			if hasSprite then
				local sprite = IsoSprite.new()
				sprite:setName("street_curbs_StopTheBlindingLights")
				fire:setSprite(sprite)
			end
			t.equal(fire:getSprite() ~= nil, hasSprite)
		end,
		-- Three pictures, because flames and smoke move.
		wait = function(t)
			t.data.count = t.data.count or 0
			if t.data.count < 3 and wait(t, 1000 + 400 * t.data.count) then
				t.data.count = t.data.count + 1
				takeScreenshot(name:gsub(" ", "_") .. "_" .. t.data.count .. ".png")
			end
			return t.data.count == 3 and wait(t, 2600)
		end }
end

local function seeFire(name)
	return { on = "client1", name = name, timeout = 20, wait = function(t) return getPlace() and getPlace():getFire() and wait(t, 1000) end }
end

return {
	clients = 1,
	mods = { "../Contents/mods/StopTheBlindingLights" },
	steps = {
		{ on = "server", name = "allow teleporting", run = function()
			getServerOptions():changeOption("AntiCheatSpeed", "4")
			getClimateManager():getClimateFloat(ClimateManager.FLOAT_FOG_INTENSITY):setEnableAdmin(true)
			getClimateManager():getClimateFloat(ClimateManager.FLOAT_FOG_INTENSITY):setAdminValue(0)
			getClimateManager():transmitClientChangeAdminVars()
		end },
		{ on = "client1", name = "client1 in place", timeout = 30, run = function()
			local player = getPlayer()
			player:setX(X) player:setY(Y) player:setZ(0)
			player:setLastX(X) player:setLastY(Y) player:setLastZ(0)
			Events.OnTick.Add(function()
				local zombies = getCell():getZombieList()
				for i = zombies:size() - 1, 0, -1 do
					local zombie = zombies:get(i)
					zombie:removeFromWorld()
					zombie:removeFromSquare()
				end
				player:faceLocation(X + 2, Y)
			end)
			ISUIHandler.setVisibleAllUI(false)
		end, wait = function(t) return getPlace() and wait(t, 5000) end },
		{ on = "server", name = "make smoke", timeout = 20, wait = getPlace,
			check = function() IsoFireManager.StartSmoke(getCell(), getPlace(), true, 100, 2900) end },
		seeFire("the smoke is there"),
		picture("smoke before", false),
		picture("smoke after", true),
		{ on = "client1", name = "stop the smoke", run = function() getPlace():transmitStopFire() getPlace():stopFire() end,
			wait = function(t) return wait(t, 1500) end },
		{ on = "server", name = "light a fire", run = function() IsoFireManager.StartFire(getCell(), getPlace(), true, 100, 2900) end },
		seeFire("the fire is there"),
		picture("fire before", false),
		picture("fire after", true),
	},
}
