-- Keeps the picture whole when a fire is between you and a sneaking player.
--
-- To decide whether you see a sneaking player, the game reads the sprite of every object on the line between you
-- (IsoPlayer.checkCanSeeClient). A fire has no sprite, so this throws an exception in the middle of drawing, in every
-- frame. Here such fires get an empty sprite just before the frame is drawn. The flames are separate animations and
-- stay as they are.

-- With a sprite, a fire would count as something that a sledgehammer can destroy. ISDestroyCursor leaves names that
-- begin like this alone.
local SPRITE_NAME = "street_curbs_StopTheBlindingLights"
-- The game does not look further than this (IsoPlayer.calculateMaxDist).
local MAX_DISTANCE = 320
-- Where the line passes this close to a corner, rounding decides which square the game takes, so both are checked.
local CORNER = 0.01
local INFINITE = 1000000000

local emptySprite

local function fixSquare(x, y, z)
	local square = getCell():getGridSquare(x, y, z)
	if not square or not square:getFire() then return end
	local objects = square:getObjects()
	for i = 0, objects:size() - 1 do
		local object = objects:get(i)
		if instanceof(object, "IsoFire") and not object:getSprite() then
			if not emptySprite then
				emptySprite = IsoSprite.new()
				emptySprite:setName(SPRITE_NAME)
			end
			object:setSprite(emptySprite)
		end
	end
end

-- The same squares as in PolygonalMap2.supercover, which the game uses for this.
local function fixLine(x0, y0, x1, y1, z)
	local dx, dy = math.abs(x1 - x0), math.abs(y1 - y0)
	local x, y = math.floor(x0), math.floor(y0)
	local stepX, stepY = x1 > x0 and 1 or -1, y1 > y0 and 1 or -1
	local count = 1 + math.abs(math.floor(x1) - x) + math.abs(math.floor(y1) - y)
	local toNextX = dx == 0 and INFINITE or (x1 > x0 and x + 1 - x0 or x0 - x) * dy
	local toNextY = dy == 0 and INFINITE or (y1 > y0 and y + 1 - y0 or y0 - y) * dx
	local difference = toNextX - toNextY
	for _ = 1, count do
		fixSquare(x, y, z)
		if math.abs(difference) < CORNER then
			fixSquare(x + stepX, y, z)
			fixSquare(x, y + stepY, z)
		end
		if difference > 0 then
			y = y + stepY
			difference = difference - dx
		else
			x = x + stepX
			difference = difference + dy
		end
	end
end

-- OnTick is the last event before the frame is drawn, after all movement and everything new from the server.
local function onTick()
	if not isClient() or not getServerOptions():getBoolean("SneakModeHideFromOtherPlayers") then return end
	local others = getOnlinePlayers()
	for i = 0, others:size() - 1 do
		local other = others:get(i)
		if other:isSneaking() and other:getCurrentSquare() then
			for n = 0, getNumActivePlayers() - 1 do
				local player = getSpecificPlayer(n)
				if player and player ~= other and player:DistTo(other) <= MAX_DISTANCE then
					fixLine(other:getX(), other:getY(), player:getX(), player:getY(), math.floor(player:getZ()))
				end
			end
		end
	end
end

Events.OnTick.Add(onTick)
