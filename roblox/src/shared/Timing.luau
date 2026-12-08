-- Vertical gauge. Marker 1 is the top (PERFECT), marker 0 is the bottom (MISS).
-- Luck widens the green band. The throw still happens; the band only scales coins.
local Timing = {}

local DEFS = {
	PERFECT = {
		id = "PERFECT",
		mult = 2,
		growth = 1.45,
		color = Color3.fromRGB(70, 220, 95),
	},
	GREAT = {
		id = "GREAT",
		mult = 1.5,
		growth = 1.15,
		color = Color3.fromRGB(255, 214, 48),
	},
	OK = {
		id = "OK",
		mult = 1.15,
		growth = 1,
		color = Color3.fromRGB(255, 150, 40),
	},
	MISS = {
		id = "MISS",
		mult = 0.7,
		growth = 0.6,
		color = Color3.fromRGB(230, 55, 55),
	},
}

Timing.byId = DEFS

function Timing.bands(luck)
	luck = math.clamp(tonumber(luck) or 0, 0, 25)
	local perfectH = math.clamp(0.13 + luck * 0.009, 0.13, 0.38)
	local greatH = 0.16
	local okH = 0.18
	local used = perfectH + greatH + okH
	if used > 0.9 then
		local scale = 0.9 / used
		perfectH *= scale
		greatH *= scale
		okH *= scale
	end
	local pMin = 1 - perfectH
	local gMin = pMin - greatH
	local oMin = gMin - okH
	return {
		{
			id = "PERFECT",
			min = pMin,
			max = 1,
			mult = DEFS.PERFECT.mult,
			growth = DEFS.PERFECT.growth,
			color = DEFS.PERFECT.color,
		},
		{
			id = "GREAT",
			min = gMin,
			max = pMin,
			mult = DEFS.GREAT.mult,
			growth = DEFS.GREAT.growth,
			color = DEFS.GREAT.color,
		},
		{
			id = "OK",
			min = oMin,
			max = gMin,
			mult = DEFS.OK.mult,
			growth = DEFS.OK.growth,
			color = DEFS.OK.color,
		},
		{
			id = "MISS",
			min = 0,
			max = oMin,
			mult = DEFS.MISS.mult,
			growth = DEFS.MISS.growth,
			color = DEFS.MISS.color,
		},
	}
end

function Timing.zoneAt(marker, luck)
	local value = tonumber(marker)
	if not value or value ~= value then
		value = 0
	end
	value = math.clamp(value, 0, 1)
	local bands = Timing.bands(luck)
	if value >= bands[1].min then
		return bands[1]
	elseif value >= bands[2].min then
		return bands[2]
	elseif value >= bands[3].min then
		return bands[3]
	end
	return bands[4]
end

return Timing
