-- Rarity colors, payouts, pet boosts, and the reaction each tier plays when fed.
local Rarities = {}

local ORDER = {
	{
		id = "Common",
		color = Color3.fromRGB(198, 198, 198),
		coinMult = 1,
		petBoost = 0.08,
		reaction = "hop",
		order = 1,
	},
	{
		id = "Uncommon",
		color = Color3.fromRGB(78, 206, 96),
		coinMult = 2,
		petBoost = 0.15,
		reaction = "bounce",
		order = 2,
	},
	{
		id = "Rare",
		color = Color3.fromRGB(70, 150, 255),
		coinMult = 4,
		petBoost = 0.28,
		reaction = "spin",
		order = 3,
	},
	{
		id = "Epic",
		color = Color3.fromRGB(176, 86, 255),
		coinMult = 9,
		petBoost = 0.45,
		reaction = "spiral",
		order = 4,
	},
	{
		id = "Legendary",
		color = Color3.fromRGB(255, 196, 48),
		coinMult = 20,
		petBoost = 0.75,
		reaction = "pulse",
		order = 5,
	},
	{
		id = "Mythic",
		color = Color3.fromRGB(255, 64, 150),
		coinMult = 45,
		petBoost = 1.2,
		reaction = "shimmer",
		order = 6,
	},
	{
		id = "Secret",
		color = Color3.fromRGB(40, 255, 220),
		coinMult = 100,
		petBoost = 1.8,
		reaction = "flicker",
		order = 7,
	},
	{
		id = "Divine",
		color = Color3.fromRGB(255, 244, 210),
		coinMult = 220,
		petBoost = 3,
		reaction = "beam",
		order = 8,
	},
}

Rarities.ordered = ORDER
Rarities.byId = {}

for _, rarity in ipairs(ORDER) do
	Rarities.byId[rarity.id] = rarity
end

return Rarities
