local Rarities = require(script.Parent.Rarities)

local Pets = {}

Pets.MAX_OWNED = 24
Pets.MAX_EQUIPPED = 3

local NAMES = {
	Common = { "Pebble", "Sprout", "Button", "Nibs" },
	Uncommon = { "Moss", "Brook", "Clover", "Pip" },
	Rare = { "Ripple", "Indigo", "Breeze", "Cobalt" },
	Epic = { "Dusk", "Velvet", "Orchid", "Nimbus" },
	Legendary = { "Sol", "Aurora", "Gilded", "Ember" },
	Mythic = { "Prism", "Fable", "Zephyr", "Mythling" },
	Secret = { "Veil", "Umbra", "Cipher", "Hush" },
	Divine = { "Halo", "Seraph", "Lumen", "Aether" },
}

local BASE_WEIGHT = {
	Common = 560,
	Uncommon = 180,
	Rare = 55,
	Epic = 16,
	Legendary = 4,
	Mythic = 0.7,
	Secret = 0.12,
	Divine = 0.02,
}

Pets.eggs = {
	{ id = "basic", name = "Basic Egg", cost = 150, bias = 0 },
	{ id = "spark", name = "Spark Egg", cost = 1600, bias = 1 },
	{ id = "gleam", name = "Gleam Egg", cost = 16000, bias = 2 },
	{ id = "astral", name = "Astral Egg", cost = 160000, bias = 3 },
	{ id = "divine", name = "Divine Egg", cost = 1600000, bias = 4 },
}

Pets.eggById = {}
for _, egg in ipairs(Pets.eggs) do
	Pets.eggById[egg.id] = egg
end

function Pets.weights(luck, bias)
	luck = math.clamp(tonumber(luck) or 0, 0, 25)
	bias = math.clamp(tonumber(bias) or 0, 0, 8)
	local rows = {}
	local total = 0
	for index, rarity in ipairs(Rarities.ordered) do
		local weight = BASE_WEIGHT[rarity.id]
		weight *= (1 + luck * 0.045) ^ (index - 1)
		weight *= (1.22 ^ bias) ^ (index - 1)
		table.insert(rows, { id = rarity.id, weight = weight })
		total += weight
	end
	return rows, total
end

function Pets.roll(luck, bias)
	local rows, total = Pets.weights(luck, bias)
	local pick = Random.new():NextNumber(0, total)
	local acc = 0
	for _, row in ipairs(rows) do
		acc += row.weight
		if pick <= acc then
			return row.id
		end
	end
	return "Common"
end

function Pets.create(rarityId)
	local pool = NAMES[rarityId] or NAMES.Common
	local name = pool[math.random(1, #pool)]
	return {
		uid = game:GetService("HttpService"):GenerateGUID(false),
		rarity = rarityId,
		name = name,
	}
end

return Pets
