local Rarities = require(script.Parent.Rarities)

local Config = {}

function Config.range(level)
	return 24 + (tonumber(level) or 0) * 6
end

function Config.cooldown(level)
	return math.max(0.2, 0.75 - (tonumber(level) or 0) * 0.027)
end

function Config.foodCount(level)
	return 1 + (tonumber(level) or 0)
end

function Config.capacity(level)
	return 12 + (tonumber(level) or 0) * 6
end

function Config.coinUpgrade(level)
	return 1 + (tonumber(level) or 0) * 0.22
end

function Config.rebirthCost(rebirths)
	return math.floor(2500 * (2.2 ^ (tonumber(rebirths) or 0)))
end

function Config.rebirthMultiplier(rebirths)
	return 1 + (tonumber(rebirths) or 0) * 0.65
end

function Config.petMultiplier(data)
	local boost = 0
	if not data then
		return 1
	end
	local byUid = {}
	for _, pet in ipairs(data.pets or {}) do
		byUid[pet.uid] = pet
	end
	for _, uid in ipairs(data.equipped or {}) do
		local pet = byUid[uid]
		if pet then
			local rarity = Rarities.byId[pet.rarity]
			if rarity then
				boost += rarity.petBoost
			end
		end
	end
	return 1 + boost
end

function Config.petRefund(rarityId)
	local rarity = Rarities.byId[rarityId]
	if not rarity then
		return 10
	end
	return math.max(10, math.floor(20 * math.sqrt(rarity.coinMult)))
end

-- A loved PERFECT on a forest Common with no upgrades is exactly 20 coins.
function Config.feedCoins(data, world, rarity, loved, zone, ascended, times)
	local upgrades = data.upgrades or {}
	local amount = 5
		* rarity.coinMult
		* (loved and 2 or 1)
		* zone.mult
		* world.pay
		* Config.coinUpgrade(upgrades.coins)
		* Config.rebirthMultiplier(data.rebirths)
		* Config.petMultiplier(data)
	if ascended then
		amount *= 1.35
	end
	amount *= math.max(1, times or 1)
	return math.max(1, math.floor(amount + 0.5))
end

function Config.feedGrowth(loved, zone, times)
	return 7 * (loved and 1.8 or 1) * zone.growth * math.max(1, times or 1)
end

return Config
