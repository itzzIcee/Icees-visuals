local Upgrades = {}

-- Order matches the feed loop: throw, then income, then automation.
local ORDER = {
	{
		id = "range",
		name = "Throw Range",
		desc = "+6 studs",
		max = 20,
		base = 40,
		growth = 1.38,
	},
	{
		id = "speed",
		name = "Throw Speed",
		desc = "Shorter cooldown",
		max = 20,
		base = 55,
		growth = 1.38,
	},
	{
		id = "count",
		name = "Food Count",
		desc = "+1 food per throw",
		max = 5,
		base = 180,
		growth = 1.72,
	},
	{
		id = "coins",
		name = "Coin Multiplier",
		desc = "+22% coins",
		max = 25,
		base = 90,
		growth = 1.42,
	},
	{
		id = "luck",
		name = "Luck",
		desc = "Wider PERFECT + better eggs",
		max = 25,
		base = 120,
		growth = 1.45,
	},
	{
		id = "autoThrow",
		name = "Auto Throw",
		desc = "Auto, counts as GREAT",
		max = 1,
		base = 4500,
		growth = 1,
	},
	{
		id = "capacity",
		name = "Food Capacity",
		desc = "+6 pouch size",
		max = 12,
		base = 70,
		growth = 1.4,
	},
	{
		id = "autoCollect",
		name = "Auto Collect",
		desc = "Coin orbs fly to you",
		max = 1,
		base = 1800,
		growth = 1,
	},
}

Upgrades.ordered = ORDER
Upgrades.byId = {}

for _, def in ipairs(ORDER) do
	Upgrades.byId[def.id] = def
end

function Upgrades.cost(id, level)
	local def = Upgrades.byId[id]
	level = tonumber(level) or 0
	if not def or level >= def.max then
		return nil
	end
	return math.floor(def.base * (def.growth ^ level))
end

return Upgrades
