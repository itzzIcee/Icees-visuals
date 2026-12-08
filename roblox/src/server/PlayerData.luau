local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Format = require(game.ReplicatedStorage.Shared.Format)
local Rarities = require(game.ReplicatedStorage.Shared.Rarities)
local Upgrades = require(game.ReplicatedStorage.Shared.Upgrades)
local Worlds = require(game.ReplicatedStorage.Shared.Worlds)
local Remotes = require(script.Parent.Remotes)

local PlayerData = {}

local cache = {}
local discoverDirty = {}
local store = nil

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("FeedEvolve_v1")
	end)
	if ok then
		store = result
	else
		warn("[Feed & Evolve] DataStore unavailable (" .. tostring(result) .. "). Progress lasts for this session only.")
	end
end

local function finite(value, fallback)
	if type(value) == "number" and value == value and value > -math.huge and value < math.huge then
		return value
	end
	return fallback
end

local function blankUpgrades()
	local upgrades = {}
	for _, def in ipairs(Upgrades.ordered) do
		upgrades[def.id] = 0
	end
	return upgrades
end

local function defaultData()
	return {
		coins = 0,
		earned = 0,
		rebirths = 0,
		upgrades = blankUpgrades(),
		world = "GreenForest",
		unlocked = { GreenForest = true },
		discovered = {},
		secrets = {},
		pets = {},
		equipped = {},
		food = Config.capacity(0),
	}
end

local function sanitize(saved)
	local data = defaultData()
	if type(saved) ~= "table" then
		return data
	end
	data.coins = math.max(0, finite(saved.coins, 0))
	data.earned = math.max(0, finite(saved.earned, 0))
	data.rebirths = math.clamp(math.floor(finite(saved.rebirths, 0)), 0, 100000)
	if type(saved.upgrades) == "table" then
		for _, def in ipairs(Upgrades.ordered) do
			local level = math.floor(finite(saved.upgrades[def.id], 0))
			data.upgrades[def.id] = math.clamp(level, 0, def.max)
		end
	end
	data.food = math.clamp(math.floor(finite(saved.food, data.food)), 0, 500)

	local highest = 1
	if type(saved.unlocked) == "table" then
		for id, on in pairs(saved.unlocked) do
			local world = Worlds.byId[id]
			if on == true and world then
				highest = math.max(highest, world.order)
			end
		end
	end
	for _, world in ipairs(Worlds.ordered) do
		if world.order <= highest then
			data.unlocked[world.id] = true
		end
	end

	local world = Worlds.byId[saved.world]
	if world and data.unlocked[world.id] then
		data.world = world.id
	end

	if type(saved.discovered) == "table" then
		for key, on in pairs(saved.discovered) do
			if on == true and type(key) == "string" then
				data.discovered[key] = true
			end
		end
	end
	if type(saved.secrets) == "table" then
		for id, on in pairs(saved.secrets) do
			if on == true and Worlds.byId[id] then
				data.secrets[id] = true
			end
		end
	end

	if type(saved.pets) == "table" then
		for _, pet in ipairs(saved.pets) do
			if type(pet) == "table" and type(pet.uid) == "string" and Rarities.byId[pet.rarity] and type(pet.name) == "string" then
				table.insert(data.pets, {
					uid = pet.uid,
					rarity = pet.rarity,
					name = string.sub(pet.name, 1, 24),
				})
			end
			if #data.pets >= 24 then
				break
			end
		end
	end
	local owned = {}
	for _, pet in ipairs(data.pets) do
		owned[pet.uid] = true
	end
	if type(saved.equipped) == "table" then
		for _, uid in ipairs(saved.equipped) do
			if type(uid) == "string" and owned[uid] and #data.equipped < 3 then
				table.insert(data.equipped, uid)
			end
		end
	end
	return data
end

local function leaderInt(parent, name)
	local value = Instance.new("IntValue")
	value.Name = name
	value.Parent = parent
	return value
end

function PlayerData.pushStats(player)
	local data = cache[player]
	if not data then
		return
	end
	local cap = Config.capacity(data.upgrades.capacity)
	player:SetAttribute("Coins", data.coins)
	player:SetAttribute("Earned", data.earned)
	player:SetAttribute("Rebirths", data.rebirths)
	player:SetAttribute("Food", data.food)
	player:SetAttribute("FoodCap", cap)
	player:SetAttribute("World", data.world)
	player:SetAttribute("Luck", data.upgrades.luck)
	player:SetAttribute("Range", Config.range(data.upgrades.range))
	player:SetAttribute("AutoThrow", data.upgrades.autoThrow >= 1)
	player:SetAttribute("AutoCollect", data.upgrades.autoCollect >= 1)
	local found = 0
	for _, on in pairs(data.discovered) do
		if on then
			found += 1
		end
	end
	player:SetAttribute("Discovered", found)

	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local coins = stats:FindFirstChild("Coins")
		local rebirths = stats:FindFirstChild("Rebirths")
		if coins then
			coins.Value = math.clamp(math.floor(data.coins), 0, 2147483647)
		end
		if rebirths then
			rebirths.Value = math.clamp(data.rebirths, 0, 2147483647)
		end
	end
end

function PlayerData.snapshot(player)
	local data = cache[player]
	if not data then
		return nil
	end
	local upgrades = {}
	for key, level in pairs(data.upgrades) do
		upgrades[key] = level
	end
	local pets = {}
	for _, pet in ipairs(data.pets) do
		table.insert(pets, { uid = pet.uid, rarity = pet.rarity, name = pet.name })
	end
	return {
		upgrades = upgrades,
		pets = pets,
		equipped = table.clone(data.equipped),
		unlocked = table.clone(data.unlocked),
		discovered = table.clone(data.discovered),
		secrets = table.clone(data.secrets),
		world = data.world,
		rebirths = data.rebirths,
	}
end

function PlayerData.sync(player)
	if not cache[player] then
		return
	end
	PlayerData.pushStats(player)
	Remotes.Sync:FireClient(player, PlayerData.snapshot(player))
end

function PlayerData.get(player)
	return cache[player]
end

function PlayerData.addCoins(player, amount, countsForRebirth)
	local data = cache[player]
	if not data then
		return
	end
	amount = math.floor(finite(amount, 0))
	if amount == 0 then
		return
	end
	data.coins = math.max(0, data.coins + amount)
	if countsForRebirth and amount > 0 then
		data.earned += amount
	end
	PlayerData.pushStats(player)
end

function PlayerData.spend(player, amount)
	local data = cache[player]
	amount = math.floor(finite(amount, 0))
	if not data or amount < 0 or data.coins < amount then
		return false
	end
	data.coins -= amount
	PlayerData.pushStats(player)
	return true
end

function PlayerData.consumeFood(player, count)
	local data = cache[player]
	count = math.floor(count)
	if not data or count < 1 or data.food < count then
		return false
	end
	data.food -= count
	player:SetAttribute("Food", data.food)
	return true
end

function PlayerData.refill(player)
	local data = cache[player]
	if not data then
		return
	end
	local cap = Config.capacity(data.upgrades.capacity)
	if data.food < cap then
		data.food += 1
		player:SetAttribute("Food", data.food)
		player:SetAttribute("FoodCap", cap)
	end
end

function PlayerData.markDiscovered(player, key)
	local data = cache[player]
	if not data or data.discovered[key] then
		return false
	end
	data.discovered[key] = true
	discoverDirty[player] = true
	return true
end

function PlayerData.flushDiscover(player)
	if discoverDirty[player] then
		discoverDirty[player] = nil
		PlayerData.sync(player)
	end
end

function PlayerData.foundSecret(player, worldId)
	local data = cache[player]
	if not data or data.secrets[worldId] then
		return false
	end
	data.secrets[worldId] = true
	PlayerData.sync(player)
	return true
end

function PlayerData.save(player)
	if not store then
		return
	end
	local data = cache[player]
	if not data then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("u" .. player.UserId, data)
	end)
	if not ok then
		warn("[Feed & Evolve] Could not save " .. player.Name .. ": " .. tostring(err))
	end
end

function PlayerData.load(player)
	local saved = nil
	if store then
		local ok, result = pcall(function()
			return store:GetAsync("u" .. player.UserId)
		end)
		if ok then
			saved = result
		else
			warn("[Feed & Evolve] Could not load " .. player.Name .. ": " .. tostring(result))
		end
	end
	local data = sanitize(saved)
	cache[player] = data

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	leaderInt(stats, "Coins")
	leaderInt(stats, "Rebirths")
	stats.Parent = player

	PlayerData.sync(player)
	return data
end

function PlayerData.forget(player)
	cache[player] = nil
	discoverDirty[player] = nil
end

function PlayerData.toastCost(amount)
	return "Need " .. Format.short(amount) .. " coins"
end

function PlayerData.start()
	task.spawn(function()
		while true do
			task.wait(1.35)
			for _, player in ipairs(Players:GetPlayers()) do
				PlayerData.refill(player)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in ipairs(Players:GetPlayers()) do
				PlayerData.save(player)
			end
		end
	end)
	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			PlayerData.save(player)
		end
	end)
end

return PlayerData
