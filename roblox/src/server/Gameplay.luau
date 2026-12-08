local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Format = require(game.ReplicatedStorage.Shared.Format)
local Pets = require(game.ReplicatedStorage.Shared.Pets)
local Rarities = require(game.ReplicatedStorage.Shared.Rarities)
local Timing = require(game.ReplicatedStorage.Shared.Timing)
local Upgrades = require(game.ReplicatedStorage.Shared.Upgrades)
local Worlds = require(game.ReplicatedStorage.Shared.Worlds)
local Animals = require(script.Parent.Animals)
local Orbs = require(script.Parent.Orbs)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local Gameplay = {}

local projectiles = {}
local cooldowns = {}
local actionAt = {}
local toastAt = {}

local function playerFromHit(hit)
	local current = hit
	while current and current ~= workspace do
		local player = Players:GetPlayerFromCharacter(current)
		if player then
			return player
		end
		current = current.Parent
	end
	return nil
end

local function toast(player, text)
	if not player or not player.Parent then
		return
	end
	local key = tostring(player.UserId) .. text
	local now = os.clock()
	if (toastAt[key] or 0) + 1.15 > now then
		return
	end
	toastAt[key] = now
	Remotes.Fx:FireClient(player, { kind = "toast", text = text })
end

function Gameplay.toast(player, text)
	toast(player, text)
end

local function gated(player, seconds)
	local now = os.clock()
	if (actionAt[player] or 0) + seconds > now then
		return true
	end
	actionAt[player] = now
	return false
end

function Gameplay.place(player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local world = Worlds.byId[data.world]
	local character = player.Character
	if not world or not character then
		return
	end
	local pos = world.spawn
	local look = Vector3.new(world.origin.X, pos.Y, world.origin.Z)
	if (look - pos).Magnitude < 1 then
		look = pos + Vector3.new(1, 0, 0)
	end
	character:PivotTo(CFrame.lookAt(pos, look))
end

local function makeFood(food, position)
	local mesh
	if food.shape == "wedge" then
		mesh = Instance.new("WedgePart")
	else
		mesh = Instance.new("Part")
		if food.shape == "ball" then
			mesh.Shape = Enum.PartType.Ball
		elseif food.shape == "cylinder" then
			mesh.Shape = Enum.PartType.Cylinder
		end
	end
	mesh.Name = "Food"
	mesh.Size = Vector3.new(1.15, 1.15, 1.15)
	mesh.Color = food.color
	mesh.Material = Enum.Material.SmoothPlastic
	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CanQuery = false
	mesh.CanTouch = false
	mesh.CFrame = CFrame.new(position)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 0.45, 0)
	top.Parent = mesh
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -0.45, 0)
	bottom.Parent = mesh
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 0.18
	trail.MinLength = 0.04
	trail.Color = ColorSequence.new(food.color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = mesh
	mesh.Parent = workspace:FindFirstChild("Effects") or workspace
	return mesh
end

local function arcPoint(a, b, height, alpha)
	return a:Lerp(b, alpha) + Vector3.new(0, math.sin(alpha * math.pi) * height, 0)
end

local function resolveVolley(volley)
	local player = volley.player
	if not player.Parent then
		return
	end
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local any = false
	for model, times in pairs(volley.hits) do
		local state = Animals.get(model)
		if state then
			local world = Worlds.byId[state.worldId]
			local def = world.animals[state.index]
			local rarity = Rarities.byId[def.rarity]
			local loved = def.food == volley.foodId
			local wasAscended = state.ascended
			local growth = wasAscended and 0 or Config.feedGrowth(loved, volley.zone, times)
			PlayerData.markDiscovered(player, state.worldId .. "/" .. def.id)
			local evo = Animals.addGrowth(model, growth)
			if evo then
				any = true
				if evo.discover then
					PlayerData.markDiscovered(player, evo.discover)
				end
				local amount = Config.feedCoins(data, world, rarity, loved, volley.zone, wasAscended, times)
				if evo.ascendedNow then
					amount = math.floor(amount * 4)
				end
				local pos = evo.pos or state.pos
				Orbs.drop(player, amount, pos, volley.zone)
				Remotes.Fx:FireClient(player, {
					kind = "feed",
					zone = volley.zone.id,
					color = volley.zone.color,
					amount = amount,
					pos = pos,
					loved = loved,
					evolved = evo.evolved,
					ascended = evo.ascendedNow,
					animalName = evo.animalName or def.name,
				})
			end
		end
	end
	PlayerData.flushDiscover(player)
	if not any and not volley.auto then
		toast(player, "No animal there")
	end
end

local function launch(player, foodId, targetPos, marker, quiet)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local world = Worlds.byId[data.world]
	if not world then
		return
	end
	if type(foodId) ~= "string" then
		return
	end
	local food = Worlds.foodById(world, foodId)
	if not food then
		if not quiet then
			toast(player, "Pick a food from this world")
		end
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local now = os.clock()
	if now < (cooldowns[player] or 0) then
		return
	end
	local count = math.min(Config.foodCount(data.upgrades.count), data.food)
	if count < 1 then
		if not quiet then
			toast(player, "Pouch is empty")
		end
		return
	end
	if typeof(targetPos) ~= "Vector3" then
		return
	end
	if targetPos.X ~= targetPos.X or targetPos.Y ~= targetPos.Y or targetPos.Z ~= targetPos.Z then
		return
	end
	if (targetPos - hrp.Position).Magnitude > 2000 then
		return
	end

	local origin = hrp.Position + Vector3.new(0, 2.2, 0) + hrp.CFrame.LookVector * 1.2
	local flat = Vector3.new(targetPos.X - origin.X, 0, targetPos.Z - origin.Z)
	if flat.Magnitude < 0.25 then
		local look = hrp.CFrame.LookVector
		flat = Vector3.new(look.X, 0, look.Z)
	end
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	local range = Config.range(data.upgrades.range)
	if flat.Magnitude > range then
		flat = flat.Unit * range
	end
	local land = Vector3.new(origin.X + flat.X, world.surfaceY + 1.4, origin.Z + flat.Z)
	if not PlayerData.consumeFood(player, count) then
		return
	end
	cooldowns[player] = now + Config.cooldown(data.upgrades.speed)

	local zone = marker == nil and Timing.byId.GREAT or Timing.zoneAt(marker, data.upgrades.luck)
	local right = flat.Unit:Cross(Vector3.yAxis)
	if right.Magnitude < 0.1 then
		right = Vector3.xAxis
	else
		right = right.Unit
	end

	local volley = {
		left = count,
		hits = {},
		player = player,
		foodId = food.id,
		zone = zone,
		worldId = world.id,
		auto = quiet == true,
	}
	local distance = (land - origin).Magnitude
	local duration = math.clamp(distance / (52 + data.upgrades.speed * 6), 0.28, 0.9)
	local height = 6 + distance * 0.08
	for index = 1, count do
		local offset = (index - (count + 1) / 2) * 3.5
		table.insert(projectiles, {
			part = makeFood(food, origin),
			origin = origin,
			dest = land + right * offset,
			height = height,
			duration = duration,
			elapsed = 0,
			volley = volley,
			worldId = world.id,
		})
	end
end

local function travel(player, destId)
	if type(destId) ~= "string" or gated(player, 0.45) then
		return
	end
	local data = PlayerData.get(player)
	local dest = Worlds.byId[destId]
	if not data or not dest then
		return
	end
	if not data.unlocked[dest.id] then
		local highest = 0
		for id, on in pairs(data.unlocked) do
			local world = Worlds.byId[id]
			if on and world then
				highest = math.max(highest, world.order)
			end
		end
		if dest.order ~= highest + 1 then
			toast(player, "Unlock the worlds in order")
			return
		end
		if data.coins < dest.unlockCost then
			toast(player, "Need " .. Format.short(dest.unlockCost) .. " coins")
			return
		end
		if not PlayerData.spend(player, dest.unlockCost) then
			return
		end
		data.unlocked[dest.id] = true
		toast(player, "Unlocked " .. dest.name)
	end
	data.world = dest.id
	if dest.spawnPad then
		player.RespawnLocation = dest.spawnPad
	end
	Gameplay.place(player)
	PlayerData.sync(player)
end

local function buyUpgrade(player, upgradeId)
	if type(upgradeId) ~= "string" or gated(player, 0.12) then
		return
	end
	local data = PlayerData.get(player)
	local def = Upgrades.byId[upgradeId]
	if not data or not def then
		return
	end
	local level = data.upgrades[upgradeId] or 0
	if level >= def.max then
		toast(player, "Max level")
		return
	end
	local cost = Upgrades.cost(upgradeId, level)
	if not cost or not PlayerData.spend(player, cost) then
		toast(player, "Need " .. Format.short(cost or 0) .. " coins")
		return
	end
	data.upgrades[upgradeId] = level + 1
	if upgradeId == "capacity" then
		player:SetAttribute("FoodCap", Config.capacity(data.upgrades.capacity))
	end
	PlayerData.sync(player)
end

local function buyEgg(player, eggId)
	if type(eggId) ~= "string" or gated(player, 0.15) then
		return
	end
	local data = PlayerData.get(player)
	local egg = Pets.eggById[eggId]
	if not data or not egg then
		return
	end
	if #data.pets >= Pets.MAX_OWNED then
		toast(player, "Release a pet first")
		return
	end
	if not PlayerData.spend(player, egg.cost) then
		toast(player, "Need " .. Format.short(egg.cost) .. " coins")
		return
	end
	local rarityId = Pets.roll(data.upgrades.luck, egg.bias)
	local pet = Pets.create(rarityId)
	table.insert(data.pets, pet)
	PlayerData.sync(player)
	local rarity = Rarities.byId[rarityId]
	Remotes.Fx:FireClient(player, {
		kind = "hatch",
		name = pet.name,
		rarity = rarityId,
		color = rarity.color,
	})
end

local function findPet(data, uid)
	for index, pet in ipairs(data.pets) do
		if pet.uid == uid then
			return pet, index
		end
	end
	return nil, nil
end

local function equippedIndex(data, uid)
	for index, id in ipairs(data.equipped) do
		if id == uid then
			return index
		end
	end
	return nil
end

local function togglePet(player, uid)
	if type(uid) ~= "string" or gated(player, 0.1) then
		return
	end
	local data = PlayerData.get(player)
	if not data or not findPet(data, uid) then
		return
	end
	local index = equippedIndex(data, uid)
	if index then
		table.remove(data.equipped, index)
	else
		if #data.equipped >= Pets.MAX_EQUIPPED then
			toast(player, "Unequip a pet first (max " .. Pets.MAX_EQUIPPED .. ")")
			return
		end
		table.insert(data.equipped, uid)
	end
	PlayerData.sync(player)
end

local function releasePet(player, uid)
	if type(uid) ~= "string" or gated(player, 0.1) then
		return
	end
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local pet, index = findPet(data, uid)
	if not pet then
		return
	end
	local equipped = equippedIndex(data, uid)
	if equipped then
		table.remove(data.equipped, equipped)
	end
	table.remove(data.pets, index)
	PlayerData.addCoins(player, Config.petRefund(pet.rarity), false)
	PlayerData.sync(player)
	toast(player, "Released " .. pet.name)
end

local function rebirth(player)
	if gated(player, 0.4) then
		return
	end
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local cost = Config.rebirthCost(data.rebirths)
	if data.earned < cost then
		toast(player, "Earn " .. Format.short(cost) .. " coins this life")
		return
	end
	data.rebirths += 1
	data.coins = 0
	data.earned = 0
	for _, def in ipairs(Upgrades.ordered) do
		data.upgrades[def.id] = 0
	end
	data.food = Config.capacity(0)
	PlayerData.sync(player)
	PlayerData.save(player)
	toast(player, "Rebirth " .. data.rebirths .. "! Bonus x" .. string.format("%.2f", Config.rebirthMultiplier(data.rebirths)))
end

function Gameplay.forget(player)
	cooldowns[player] = nil
	actionAt[player] = nil
end

function Gameplay.start()
	Remotes.Throw.OnServerEvent:Connect(function(player, foodId, targetPos, marker)
		launch(player, foodId, targetPos, marker, false)
	end)
	Remotes.BuyUpgrade.OnServerEvent:Connect(buyUpgrade)
	Remotes.BuyEgg.OnServerEvent:Connect(buyEgg)
	Remotes.TogglePet.OnServerEvent:Connect(togglePet)
	Remotes.ReleasePet.OnServerEvent:Connect(releasePet)
	Remotes.Rebirth.OnServerEvent:Connect(rebirth)
	Remotes.Travel.OnServerEvent:Connect(travel)
	local syncAt = {}
	Remotes.RequestSync.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if (syncAt[player] or 0) + 0.35 > now then
			return
		end
		syncAt[player] = now
		PlayerData.sync(player)
	end)

	for _, pad in ipairs(CollectionService:GetTagged("Portal")) do
		pad.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if not player then
				return
			end
			local dest = pad:GetAttribute("Destination")
			if type(dest) == "string" then
				travel(player, dest)
			end
		end)
	end

	local shrineAt = {}
	for _, stone in ipairs(CollectionService:GetTagged("Shrine")) do
		stone.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if not player then
				return
			end
			local data = PlayerData.get(player)
			local worldId = stone:GetAttribute("World")
			if not data or type(worldId) ~= "string" or data.secrets[worldId] then
				return
			end
			local now = os.clock()
			if (shrineAt[player] or 0) + 0.8 > now then
				return
			end
			shrineAt[player] = now
			PlayerData.foundSecret(player, worldId)
			local model = Animals.spawnSecret(worldId)
			local state = model and Animals.get(model)
			if state then
				PlayerData.markDiscovered(player, worldId .. "/" .. state.animalId)
				PlayerData.flushDiscover(player)
			end
			local def = Worlds.byId[worldId].animals[7]
			toast(player, "Secret found: " .. def.name)
			Remotes.Fx:FireClient(player, {
				kind = "secret",
				text = "Secret found: " .. def.name,
				color = Rarities.byId.Secret.color,
			})
		end)
	end

	for _, prompt in ipairs(CollectionService:GetTagged("TabPrompt")) do
		prompt.Triggered:Connect(function(who)
			local tab = prompt:GetAttribute("Tab")
			if type(tab) == "string" then
				Remotes.OpenTab:FireClient(who, tab)
			end
		end)
	end

	RunService.Heartbeat:Connect(function(dt)
		for index = #projectiles, 1, -1 do
			local shot = projectiles[index]
			shot.elapsed += dt
			local alpha = math.clamp(shot.elapsed / shot.duration, 0, 1)
			local pos = arcPoint(shot.origin, shot.dest, shot.height, alpha)
			if shot.part.Parent then
				shot.part.CFrame = CFrame.new(pos) * CFrame.Angles(alpha * 8, alpha * 5, 0)
			end
			if alpha >= 1 then
				shot.part:Destroy()
				table.remove(projectiles, index)
				local animal = Animals.nearest(shot.worldId, shot.dest, 12)
				local volley = shot.volley
				if animal then
					volley.hits[animal] = (volley.hits[animal] or 0) + 1
				end
				volley.left -= 1
				if volley.left <= 0 then
					resolveVolley(volley)
				end
			end
		end

		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp.Position.Y < -20 then
				Gameplay.place(player)
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.2)
			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerData.get(player)
				if data and data.upgrades.autoThrow >= 1 and data.food >= 1 and os.clock() >= (cooldowns[player] or 0) then
					local character = player.Character
					local hrp = character and character:FindFirstChild("HumanoidRootPart")
					if hrp then
						local model = Animals.nearest(data.world, hrp.Position, Config.range(data.upgrades.range))
						local state = model and Animals.get(model)
						if state then
							local def = Worlds.byId[state.worldId].animals[state.index]
							launch(player, def.food, state.pos, nil, true)
						end
					end
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				local data = PlayerData.get(player)
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if data and hrp then
					for _, key in ipairs(Animals.idsNear(data.world, hrp.Position, 55)) do
						PlayerData.markDiscovered(player, key)
					end
					PlayerData.flushDiscover(player)
				end
			end
		end
	end)
end

return Gameplay
