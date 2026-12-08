local Worlds = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function food(id, name, r, g, b, shape)
	return {
		id = id,
		name = name,
		color = rgb(r, g, b),
		shape = shape or "ball",
	}
end

local function animal(id, name, rarity, foodId, r, g, b, silhouette, scale, speed, ears, wings, glow)
	return {
		id = id,
		name = name,
		rarity = rarity,
		food = foodId,
		tint = rgb(r, g, b),
		silhouette = silhouette,
		scale = scale,
		speed = speed,
		ears = ears,
		wings = wings or false,
		glow = glow or false,
	}
end

local function light(clock, brightness, ambient, outdoor, fog, fogStart, fogEnd)
	return {
		ClockTime = clock,
		Brightness = brightness,
		Ambient = ambient,
		OutdoorAmbient = outdoor,
		FogColor = fog,
		FogStart = fogStart,
		FogEnd = fogEnd,
	}
end

local ORDER = {
	{
		id = "GreenForest",
		name = "Green Forest",
		pay = 1,
		unlockCost = 0,
		seed = 11,
		biome = "forest",
		hint = "A cyan stone in the far corner, past the trees.",
		grass = rgb(112, 196, 74),
		dirt = rgb(118, 82, 48),
		groundMaterial = Enum.Material.Grass,
		lighting = light(14.2, 2.3, rgb(150, 160, 140), rgb(140, 155, 125), rgb(190, 220, 190), 280, 900),
		foods = {
			food("carrot", "Carrot", 255, 140, 40, "wedge"),
			food("berry", "Berry", 220, 40, 70, "ball"),
			food("apple", "Apple", 196, 40, 40, "ball"),
			food("mushroom", "Mushroom", 180, 90, 70, "cylinder"),
			food("acorn", "Acorn", 140, 90, 40, "ball"),
			food("moonpetal", "Moonpetal", 198, 170, 255, "block"),
			food("dewdrop", "Dewdrop", 120, 230, 255, "ball"),
			food("worldseed", "Worldseed", 255, 210, 80, "ball"),
		},
		animals = {
			animal("rabbit", "Rabbit", "Common", "carrot", 236, 236, 236, "hopper", 0.86, 11, "long"),
			animal("deer", "Deer", "Uncommon", "berry", 164, 120, 72, "quadruped", 1.15, 9, "short"),
			animal("fox", "Fox", "Rare", "apple", 230, 120, 40, "quadruped", 0.98, 12, "short"),
			animal("owl", "Owl", "Epic", "mushroom", 120, 86, 64, "bird", 0.9, 8, "none", true),
			animal("stag", "Stag", "Legendary", "acorn", 146, 98, 58, "quadruped", 1.32, 9, "antler"),
			animal("grove_spirit", "Grove Spirit", "Mythic", "moonpetal", 186, 150, 255, "wisp", 1.05, 8, "none", false, true),
			animal("hidden_fawn", "Hidden Fawn", "Secret", "dewdrop", 30, 32, 40, "tiny", 0.72, 11, "short"),
			animal("ancient_treant", "Ancient Treant", "Divine", "worldseed", 86, 130, 64, "tall", 1.65, 6, "horn", false, true),
		},
	},
	{
		id = "DesertWorld",
		name = "Desert World",
		pay = 1.6,
		unlockCost = 600,
		seed = 29,
		biome = "desert",
		hint = "A glowing stone beyond the cacti, in the far corner.",
		grass = rgb(222, 190, 112),
		dirt = rgb(176, 130, 72),
		groundMaterial = Enum.Material.Sand,
		lighting = light(15.4, 2.6, rgb(180, 160, 120), rgb(190, 160, 110), rgb(230, 200, 150), 240, 800),
		foods = {
			food("date", "Date", 160, 90, 40, "ball"),
			food("cactusfig", "Cactus Fig", 90, 170, 70, "ball"),
			food("sandmelon", "Sand Melon", 230, 190, 90, "ball"),
			food("oasispear", "Oasis Pear", 190, 220, 80, "ball"),
			food("sunseed", "Sun Seed", 255, 190, 60, "ball"),
			food("miragefruit", "Mirage Fruit", 120, 200, 255, "ball"),
			food("goldendate", "Golden Date", 255, 200, 80, "ball"),
			food("solarmango", "Solar Mango", 255, 150, 40, "ball"),
		},
		animals = {
			animal("sand_mouse", "Sand Mouse", "Common", "date", 210, 180, 130, "tiny", 0.6, 12, "short"),
			animal("lizard", "Lizard", "Uncommon", "cactusfig", 120, 180, 80, "serpent", 1, 9, "none"),
			animal("fennec", "Fennec", "Rare", "sandmelon", 230, 190, 140, "quadruped", 0.9, 12, "long"),
			animal("camel", "Camel", "Epic", "oasispear", 214, 176, 110, "tall", 1.45, 7, "short"),
			animal("scarab", "Scarab", "Legendary", "sunseed", 48, 42, 32, "tiny", 0.7, 10, "horn", false, true),
			animal("sand_serpent", "Sand Serpent", "Mythic", "miragefruit", 214, 170, 90, "serpent", 1.35, 8, "none", false, true),
			animal("buried_kit", "Buried Kit", "Secret", "goldendate", 24, 22, 20, "tiny", 0.68, 11, "long"),
			animal("sun_phoenix", "Sun Phoenix", "Divine", "solarmango", 255, 180, 60, "bird", 1.25, 10, "none", true, true),
		},
	},
	{
		id = "IceKingdom",
		name = "Ice Kingdom",
		pay = 2.4,
		unlockCost = 3500,
		seed = 47,
		biome = "ice",
		hint = "Look for a pale cyan light in the far icy corner.",
		grass = rgb(214, 236, 242),
		dirt = rgb(150, 170, 180),
		groundMaterial = Enum.Material.Snow,
		lighting = light(11, 2.2, rgb(160, 180, 200), rgb(170, 190, 210), rgb(210, 230, 240), 220, 780),
		foods = {
			food("iceberry", "Ice Berry", 140, 210, 255, "ball"),
			food("frostcarrot", "Frost Carrot", 180, 220, 255, "wedge"),
			food("silverfish", "Silver Fish", 190, 200, 210, "wedge"),
			food("glacierapple", "Glacier Apple", 120, 190, 230, "ball"),
			food("icemushroom", "Ice Mushroom", 200, 230, 240, "cylinder"),
			food("aurorakelp", "Aurora Kelp", 120, 255, 190, "block"),
			food("starice", "Star Ice", 230, 250, 255, "block"),
			food("snowflake", "Eternal Snowflake", 245, 250, 255, "block"),
		},
		animals = {
			animal("penguin", "Penguin", "Common", "iceberry", 36, 40, 52, "bird", 0.85, 8, "none"),
			animal("snow_hare", "Snow Hare", "Uncommon", "frostcarrot", 240, 245, 250, "hopper", 0.84, 11, "long"),
			animal("seal", "Seal", "Rare", "silverfish", 150, 160, 175, "quadruped", 1.15, 7, "none"),
			animal("arctic_fox", "Arctic Fox", "Epic", "glacierapple", 230, 236, 240, "quadruped", 0.95, 12, "short"),
			animal("snow_owl", "Snow Owl", "Legendary", "icemushroom", 200, 210, 220, "bird", 1, 8, "none", true),
			animal("polar_bear", "Polar Bear", "Mythic", "aurorakelp", 245, 248, 252, "beast", 1.55, 7, "short", false, true),
			animal("hidden_pup", "Hidden Pup", "Secret", "starice", 20, 28, 36, "tiny", 0.66, 10, "short"),
			animal("frost_wyrm", "Frost Wyrm", "Divine", "snowflake", 180, 230, 255, "serpent", 1.6, 8, "horn", false, true),
		},
	},
	{
		id = "JungleIsland",
		name = "Jungle Island",
		pay = 3.6,
		unlockCost = 18000,
		seed = 71,
		biome = "jungle",
		hint = "A hidden glow behind the deep jungle trees.",
		grass = rgb(58, 150, 62),
		dirt = rgb(96, 70, 40),
		groundMaterial = Enum.Material.LeafyGrass,
		lighting = light(13.2, 1.9, rgb(120, 150, 110), rgb(110, 145, 100), rgb(140, 180, 130), 180, 700),
		foods = {
			food("jberry", "Jungle Berry", 220, 50, 80, "ball"),
			food("banana", "Banana", 255, 220, 60, "wedge"),
			food("mango", "Mango", 255, 170, 40, "ball"),
			food("passion", "Passion Fruit", 150, 40, 160, "ball"),
			food("cocoa", "Cocoa Pod", 120, 70, 40, "ball"),
			food("nectar", "Orchid Nectar", 255, 120, 200, "ball"),
			food("ghostpepper", "Ghost Pepper", 200, 255, 180, "wedge"),
			food("ancientfig", "Ancient Fig", 110, 150, 50, "ball"),
		},
		animals = {
			animal("tree_frog", "Tree Frog", "Common", "jberry", 70, 180, 60, "hopper", 0.7, 10, "none"),
			animal("parrot", "Parrot", "Uncommon", "banana", 40, 170, 70, "bird", 0.85, 11, "none", true),
			animal("monkey", "Monkey", "Rare", "mango", 150, 100, 60, "quadruped", 0.95, 11, "short"),
			animal("toucan", "Toucan", "Epic", "passion", 40, 48, 52, "bird", 0.95, 9, "none", true),
			animal("jaguar", "Jaguar", "Legendary", "cocoa", 200, 140, 40, "beast", 1.3, 12, "short"),
			animal("vine_serpent", "Vine Serpent", "Mythic", "nectar", 40, 140, 70, "serpent", 1.3, 8, "none", false, true),
			animal("hidden_chameleon", "Hidden Chameleon", "Secret", "ghostpepper", 20, 30, 20, "tiny", 0.7, 9, "none"),
			animal("jungle_guardian", "Jungle Guardian", "Divine", "ancientfig", 40, 120, 50, "tall", 1.7, 6, "horn", false, true),
		},
	},
	{
		id = "VolcanoWorld",
		name = "Volcano World",
		pay = 5.5,
		unlockCost = 90000,
		seed = 97,
		biome = "volcano",
		hint = "A cool cyan light against the dark lava rocks.",
		grass = rgb(62, 52, 48),
		dirt = rgb(48, 36, 32),
		groundMaterial = Enum.Material.Basalt,
		lighting = light(17.6, 1.7, rgb(140, 90, 70), rgb(150, 80, 50), rgb(180, 100, 70), 140, 640),
		foods = {
			food("emberberry", "Ember Berry", 255, 80, 40, "ball"),
			food("firepepper", "Fire Pepper", 255, 60, 30, "wedge"),
			food("magmaapple", "Magma Apple", 255, 90, 20, "ball"),
			food("sootfig", "Soot Fig", 90, 80, 76, "ball"),
			food("coreshard", "Core Shard", 255, 140, 40, "block"),
			food("flameplum", "Flame Plum", 255, 70, 90, "ball"),
			food("coalfruit", "Coal Fruit", 50, 50, 55, "ball"),
			food("magmaheart", "Heart of Magma", 255, 50, 20, "ball"),
		},
		animals = {
			animal("ash_newt", "Ash Newt", "Common", "emberberry", 90, 80, 80, "tiny", 0.7, 9, "none"),
			animal("lava_crab", "Lava Crab", "Uncommon", "firepepper", 180, 50, 30, "tiny", 0.85, 7, "horn"),
			animal("cinder_fox", "Cinder Fox", "Rare", "magmaapple", 180, 70, 30, "quadruped", 1, 12, "short"),
			animal("obsidian_bat", "Obsidian Bat", "Epic", "sootfig", 40, 40, 48, "bird", 0.9, 12, "long", true),
			animal("magma_golem", "Magma Golem", "Legendary", "coreshard", 80, 70, 70, "tall", 1.55, 6, "horn", false, true),
			animal("ember_hawk", "Ember Hawk", "Mythic", "flameplum", 255, 90, 30, "bird", 1.15, 13, "none", true, true),
			animal("hidden_salamander", "Hidden Salamander", "Secret", "coalfruit", 20, 16, 16, "serpent", 0.85, 8, "none"),
			animal("volcano_titan", "Volcano Titan", "Divine", "magmaheart", 90, 40, 30, "beast", 1.85, 6, "horn", false, true),
		},
	},
	{
		id = "CandyWorld",
		name = "Candy World",
		pay = 8.5,
		unlockCost = 450000,
		seed = 131,
		biome = "candy",
		hint = "Something un-sweet glows in the far corner.",
		grass = rgb(255, 156, 196),
		dirt = rgb(214, 120, 160),
		groundMaterial = Enum.Material.SmoothPlastic,
		lighting = light(14, 2.5, rgb(200, 160, 180), rgb(210, 150, 180), rgb(255, 190, 210), 220, 800),
		foods = {
			food("gumdrop", "Gumdrop", 255, 80, 140, "ball"),
			food("licorice", "Licorice", 50, 36, 56, "cylinder"),
			food("cookie", "Cookie", 210, 160, 90, "cylinder"),
			food("mintleaf", "Mint Leaf", 90, 220, 160, "block"),
			food("sugarcube", "Sugar Cube", 255, 250, 250, "block"),
			food("taffy", "Rainbow Taffy", 255, 120, 200, "block"),
			food("truffle", "Dark Truffle", 90, 50, 40, "ball"),
			food("fondant", "Golden Fondant", 255, 220, 120, "ball"),
		},
		animals = {
			animal("gumdrop_bunny", "Gumdrop Bunny", "Common", "gumdrop", 255, 140, 180, "hopper", 0.86, 11, "long"),
			animal("licorice_lizard", "Licorice Lizard", "Uncommon", "licorice", 40, 30, 50, "serpent", 1, 9, "none"),
			animal("cookie_bear", "Cookie Bear", "Rare", "cookie", 196, 140, 80, "beast", 1.2, 8, "short"),
			animal("mint_bird", "Mint Bird", "Epic", "mintleaf", 120, 230, 190, "bird", 0.9, 11, "none", true),
			animal("candy_unicorn", "Candy Unicorn", "Legendary", "sugarcube", 255, 190, 230, "quadruped", 1.25, 12, "horn", false, true),
			animal("sugar_drake", "Sugar Drake", "Mythic", "taffy", 255, 100, 180, "serpent", 1.4, 9, "horn", false, true),
			animal("hidden_truffle", "Hidden Truffle", "Secret", "truffle", 30, 20, 20, "tiny", 0.7, 8, "short"),
			animal("divine_confection", "Divine Confection", "Divine", "fondant", 255, 230, 180, "wisp", 1.2, 7, "none", false, true),
		},
	},
	{
		id = "SpaceWorld",
		name = "Space World",
		pay = 13,
		unlockCost = 2200000,
		seed = 173,
		biome = "space",
		hint = "A quiet cyan light off the star path, far corner.",
		grass = rgb(36, 32, 64),
		dirt = rgb(22, 20, 40),
		groundMaterial = Enum.Material.Slate,
		lighting = light(0.2, 1.35, rgb(70, 60, 110), rgb(50, 40, 90), rgb(40, 30, 70), 160, 680),
		foods = {
			food("starcrumb", "Star Crumb", 255, 240, 180, "block"),
			food("meteorchip", "Meteor Chip", 140, 130, 150, "block"),
			food("cometfruit", "Comet Fruit", 120, 180, 255, "ball"),
			food("stardust", "Stardust Melon", 180, 140, 255, "ball"),
			food("novaacorn", "Nova Acorn", 255, 180, 80, "ball"),
			food("voidberry", "Void Berry", 90, 40, 160, "ball"),
			food("eclipseseed", "Eclipse Seed", 40, 40, 60, "ball"),
			food("singularity", "Singularity Pear", 255, 255, 255, "ball"),
		},
		animals = {
			animal("moon_moth", "Moon Moth", "Common", "starcrumb", 230, 230, 200, "bird", 0.75, 10, "none", true),
			animal("asteroid_crab", "Asteroid Crab", "Uncommon", "meteorchip", 130, 120, 140, "tiny", 0.8, 7, "horn"),
			animal("comet_fox", "Comet Fox", "Rare", "cometfruit", 255, 140, 60, "quadruped", 1, 14, "short", false, true),
			animal("nebula_whale", "Nebula Whale", "Epic", "stardust", 120, 80, 200, "beast", 1.8, 6, "fin", false, true),
			animal("galaxy_stag", "Galaxy Stag", "Legendary", "novaacorn", 80, 80, 180, "quadruped", 1.4, 9, "antler", false, true),
			animal("cosmic_owl", "Cosmic Owl", "Mythic", "voidberry", 40, 30, 80, "bird", 1.1, 8, "none", true, true),
			animal("hidden_star_kit", "Hidden Star Kit", "Secret", "eclipseseed", 16, 16, 28, "tiny", 0.66, 11, "short"),
			animal("star_guardian", "Star Guardian", "Divine", "singularity", 255, 248, 220, "tall", 1.75, 7, "horn", false, true),
		},
	},
	{
		id = "SecretDimension",
		name = "Secret Dimension",
		pay = 20,
		unlockCost = 12000000,
		seed = 211,
		biome = "secret",
		hint = "The last cyan shard, in the far dark corner.",
		grass = rgb(16, 14, 28),
		dirt = rgb(10, 8, 18),
		groundMaterial = Enum.Material.SmoothPlastic,
		lighting = light(1.6, 1.15, rgb(40, 36, 70), rgb(30, 28, 60), rgb(20, 16, 40), 120, 520),
		foods = {
			food("echodrop", "Echo Drop", 180, 255, 255, "ball"),
			food("shadeberry", "Shade Berry", 80, 60, 120, "ball"),
			food("prismapple", "Prism Apple", 200, 255, 220, "ball"),
			food("riftacorn", "Rift Acorn", 160, 80, 255, "ball"),
			food("riftfruit", "Rift Fruit", 255, 80, 200, "ball"),
			food("voidplum", "Void Plum", 100, 80, 255, "ball"),
			food("oracleseed", "Oracle Seed", 255, 255, 200, "ball"),
			food("genesis", "Genesis Core", 255, 240, 180, "ball"),
		},
		animals = {
			animal("echo_wisp", "Echo Wisp", "Common", "echodrop", 180, 255, 240, "wisp", 0.85, 8, "none", false, true),
			animal("shade_hare", "Shade Hare", "Uncommon", "shadeberry", 70, 60, 90, "hopper", 0.9, 12, "long"),
			animal("prism_fox", "Prism Fox", "Rare", "prismapple", 180, 255, 200, "quadruped", 1, 13, "short", false, true),
			animal("rift_stag", "Rift Stag", "Epic", "riftacorn", 140, 80, 220, "quadruped", 1.3, 9, "antler", false, true),
			animal("dimension_drake", "Dimension Drake", "Legendary", "riftfruit", 180, 60, 200, "serpent", 1.45, 8, "horn", false, true),
			animal("void_phoenix", "Void Phoenix", "Mythic", "voidplum", 120, 80, 255, "bird", 1.2, 12, "none", true, true),
			animal("hidden_oracle", "Hidden Oracle", "Secret", "oracleseed", 20, 18, 30, "tall", 1.1, 6, "horn"),
			animal("divine_architect", "Divine Architect", "Divine", "genesis", 255, 248, 230, "wisp", 1.4, 7, "none", false, true),
		},
	},
}

local SPACING = 430

Worlds.ordered = ORDER
Worlds.byId = {}
Worlds.animalTotal = 0

for index, world in ipairs(ORDER) do
	world.order = index
	world.origin = Vector3.new((index - 1) * SPACING, 0, 0)
	Worlds.byId[world.id] = world
	Worlds.animalTotal += #world.animals
end

function Worlds.foodById(world, foodId)
	for _, item in ipairs(world.foods) do
		if item.id == foodId then
			return item
		end
	end
	return nil
end

function Worlds.validate(Rarities)
	local expect = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }
	local seenAnimals = {}
	local seenFoods = {}
	assert(#ORDER == 8, "Feed & Evolve needs 8 worlds")
	for i, world in ipairs(ORDER) do
		assert(world.order == i, world.id)
		assert(#world.animals == 8, world.id .. " needs 8 animals")
		assert(#world.foods == 8, world.id .. " needs 8 foods")
		local foods = {}
		for _, item in ipairs(world.foods) do
			assert(not seenFoods[item.id], "duplicate food " .. item.id)
			seenFoods[item.id] = true
			foods[item.id] = true
		end
		for animalIndex, def in ipairs(world.animals) do
			assert(def.rarity == expect[animalIndex], world.id .. " " .. def.id .. " rarity slot")
			assert(foods[def.food], world.id .. " " .. def.id .. " missing food " .. tostring(def.food))
			assert(Rarities.byId[def.rarity], def.rarity)
			assert(not seenAnimals[def.id], "duplicate animal " .. def.id)
			seenAnimals[def.id] = true
		end
	end
end

return Worlds
