local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Rarities = require(game.ReplicatedStorage.Shared.Rarities)
local Worlds = require(game.ReplicatedStorage.Shared.Worlds)

local Animals = {}

local live = {}
local secrets = {}
local folder

local function stageFor(growth)
	if growth >= 66 then
		return 3
	elseif growth >= 33 then
		return 2
	end
	return 1
end

local function scaleFor(growth, ascended)
	return 1 + (stageFor(growth) - 1) * 0.14 + (ascended and 0.28 or 0)
end

local function burst(position, color)
	local host = Instance.new("Part")
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.Transparency = 1
	host.Size = Vector3.new(0.4, 0.4, 0.4)
	host.Position = position
	host.Parent = workspace:FindFirstChild("Effects") or workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.Lifetime = NumberRange.new(0.35, 0.75)
	emitter.Speed = NumberRange.new(4, 11)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
	emitter.LightEmission = 0.45
	emitter.Size = NumberSequence.new(0.5, 0)
	emitter.Parent = host
	emitter:Emit(22)
	Debris:AddItem(host, 1.5)
end

local function makePart(model, name, size, cf, color, anchored)
	local block = Instance.new("Part")
	block.Name = name
	block.Size = size
	block.CFrame = cf
	block.Color = color
	block.Material = Enum.Material.SmoothPlastic
	block.Anchored = true
	block.CanCollide = false
	block.CanTouch = false
	block.CanQuery = true
	block.Massless = true
	block.TopSurface = Enum.SurfaceType.Smooth
	block.BottomSurface = Enum.SurfaceType.Smooth
	block.Parent = model
	return block
end

local function weld(root, other)
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = root
	joint.Part1 = other
	joint.Parent = root
end

local function setGrowth(model, growth)
	local body = model:FindFirstChild("Body")
	local tag = body and body:FindFirstChild("Tag")
	local bar = tag and tag:FindFirstChild("Bar")
	local fill = bar and bar:FindFirstChild("Fill")
	if fill then
		fill.Size = UDim2.fromScale(math.clamp(growth / 100, 0, 1), 1)
	end
end

local function buildModel(world, def, rarity, pos, growth, ascended)
	local scale = def.scale * scaleFor(growth, ascended)
	local tint = def.tint:Lerp(rarity.color, 0.55)
	if def.rarity == "Secret" then
		tint = Color3.fromRGB(22, 24, 32):Lerp(rarity.color, 0.2)
	elseif def.rarity == "Divine" then
		tint = Color3.fromRGB(255, 246, 220):Lerp(rarity.color, 0.22)
	end

	local bodySize
	local silhouette = def.silhouette
	if silhouette == "serpent" then
		bodySize = Vector3.new(1.6, 1.25, 2.5) * scale
	elseif silhouette == "tall" then
		bodySize = Vector3.new(2.3, 4.2, 2.1) * scale
	elseif silhouette == "beast" then
		bodySize = Vector3.new(3.3, 2.5, 4.1) * scale
	elseif silhouette == "tiny" then
		bodySize = Vector3.new(1.45, 1.15, 1.7) * scale
	elseif silhouette == "bird" then
		bodySize = Vector3.new(1.9, 1.55, 2.3) * scale
	elseif silhouette == "wisp" then
		bodySize = Vector3.new(2.1, 2.1, 2.1) * scale
	elseif silhouette == "quadruped" then
		bodySize = Vector3.new(2.1, 1.7, 3.5) * scale
	else
		bodySize = Vector3.new(2.15, 1.75, 2.35) * scale
	end

	local model = Instance.new("Model")
	model.Name = def.name
	local rootCf = CFrame.new(pos.X, world.surfaceY + 10, pos.Z)
	local root = makePart(model, "Body", bodySize, rootCf, tint, true)
	if silhouette == "wisp" then
		root.Shape = Enum.PartType.Ball
		root.Material = Enum.Material.Neon
	end

	local headSize = Vector3.new(bodySize.X * 0.7, bodySize.Y * 0.58, math.max(0.45, bodySize.Z * 0.36))
	if silhouette == "wisp" then
		headSize = bodySize * 0.42
	elseif silhouette == "tall" then
		headSize = Vector3.new(bodySize.X * 0.85, bodySize.Y * 0.28, bodySize.Z * 0.7)
	end
	local head = makePart(model, "Head", headSize, rootCf * CFrame.new(0, bodySize.Y * 0.28, -bodySize.Z * 0.48), tint, false)
	weld(root, head)

	local eyeColor = Color3.fromRGB(20, 20, 24)
	if def.rarity == "Divine" then
		eyeColor = Color3.fromRGB(255, 196, 60)
	elseif def.rarity == "Secret" then
		eyeColor = Color3.fromRGB(80, 255, 230)
	end
	local eyeSize = Vector3.new(math.max(0.16, headSize.X * 0.16), math.max(0.16, headSize.Y * 0.18), 0.1)
	local eyeZ = -headSize.Z / 2 - 0.04
	local eyeX = math.max(0.12, headSize.X * 0.22)
	for _, side in ipairs({ -1, 1 }) do
		local eye = makePart(model, "Eye", eyeSize, head.CFrame * CFrame.new(side * eyeX, headSize.Y * 0.05, eyeZ), eyeColor, false)
		weld(root, eye)
	end

	local function ear(offset, size)
		local piece = makePart(model, "Ear", size, head.CFrame * CFrame.new(offset), tint, false)
		weld(root, piece)
	end
	local ears = def.ears
	if ears == "long" then
		ear(Vector3.new(-headSize.X * 0.28, headSize.Y * 0.85, 0), Vector3.new(0.28 * scale, headSize.Y * 1.15, 0.28 * scale))
		ear(Vector3.new(headSize.X * 0.28, headSize.Y * 0.85, 0), Vector3.new(0.28 * scale, headSize.Y * 1.15, 0.28 * scale))
	elseif ears == "short" then
		ear(Vector3.new(-headSize.X * 0.32, headSize.Y * 0.55, 0), Vector3.new(0.32 * scale, 0.55 * scale, 0.28 * scale))
		ear(Vector3.new(headSize.X * 0.32, headSize.Y * 0.55, 0), Vector3.new(0.32 * scale, 0.55 * scale, 0.28 * scale))
	elseif ears == "antler" then
		ear(Vector3.new(-headSize.X * 0.3, headSize.Y * 0.9, 0), Vector3.new(0.22 * scale, headSize.Y, 0.22 * scale))
		ear(Vector3.new(headSize.X * 0.3, headSize.Y * 0.9, 0), Vector3.new(0.22 * scale, headSize.Y, 0.22 * scale))
		ear(Vector3.new(-headSize.X * 0.55, headSize.Y * 1.15, 0), Vector3.new(0.45 * scale, 0.18 * scale, 0.18 * scale))
		ear(Vector3.new(headSize.X * 0.55, headSize.Y * 1.15, 0), Vector3.new(0.45 * scale, 0.18 * scale, 0.18 * scale))
	elseif ears == "horn" then
		ear(Vector3.new(-headSize.X * 0.22, headSize.Y * 0.75, 0), Vector3.new(0.22 * scale, 0.9 * scale, 0.22 * scale))
		ear(Vector3.new(headSize.X * 0.22, headSize.Y * 0.75, 0), Vector3.new(0.22 * scale, 0.9 * scale, 0.22 * scale))
	elseif ears == "fin" then
		local finSize = Vector3.new(bodySize.X * 0.55, bodySize.Y * 0.18, bodySize.Z * 0.35)
		local left = makePart(model, "Fin", finSize, rootCf * CFrame.new(-bodySize.X * 0.55, bodySize.Y * 0.2, 0), rarity.color, false)
		local right = makePart(model, "Fin", finSize, rootCf * CFrame.new(bodySize.X * 0.55, bodySize.Y * 0.2, 0), rarity.color, false)
		weld(root, left)
		weld(root, right)
	end

	if def.wings then
		local wingSize = Vector3.new(bodySize.X * 0.95, math.max(0.18, 0.22 * scale), bodySize.Z * 0.5)
		local left = makePart(
			model,
			"Wing",
			wingSize,
			rootCf * CFrame.new(-bodySize.X * 0.75, bodySize.Y * 0.15, 0) * CFrame.Angles(0, 0, math.rad(16)),
			tint:Lerp(rarity.color, 0.35),
			false
		)
		local right = makePart(
			model,
			"Wing",
			wingSize,
			rootCf * CFrame.new(bodySize.X * 0.75, bodySize.Y * 0.15, 0) * CFrame.Angles(0, 0, math.rad(-16)),
			tint:Lerp(rarity.color, 0.35),
			false
		)
		weld(root, left)
		weld(root, right)
	end

	local legCount = 4
	if silhouette == "bird" or silhouette == "tall" then
		legCount = 2
	elseif silhouette == "serpent" or silhouette == "wisp" then
		legCount = 0
	end
	if legCount > 0 then
		local legHeight = bodySize.Y * 0.72
		local legSize = Vector3.new(math.max(0.28, bodySize.X * 0.18), legHeight, math.max(0.28, bodySize.Z * 0.14))
		local zSpots = legCount == 2 and { 0 } or { -0.28, 0.28 }
		local xSpots = { -0.28, 0.28 }
		for _, x in ipairs(xSpots) do
			for _, z in ipairs(zSpots) do
				if legCount == 2 and x == 0 then
					-- two legs only, handled below
				end
				if legCount == 4 or (legCount == 2 and z == 0) then
					local leg = makePart(
						model,
						"Leg",
						legSize,
						rootCf * CFrame.new(x * bodySize.X, -bodySize.Y * 0.55, z * bodySize.Z),
						tint:Lerp(Color3.new(0, 0, 0), 0.12),
						false
					)
					weld(root, leg)
				end
			end
		end
	end

	if silhouette == "serpent" then
		for index = 1, 2 do
			local segment = makePart(
				model,
				"Segment",
				bodySize * Vector3.new(0.82, 0.82, 0.62),
				rootCf * CFrame.new(0, -0.05 * index, bodySize.Z * 0.48 * index),
				tint,
				false
			)
			weld(root, segment)
		end
	elseif silhouette ~= "wisp" and silhouette ~= "tall" then
		local tail = makePart(
			model,
			"Tail",
			Vector3.new(bodySize.X * 0.28, bodySize.Y * 0.26, math.max(0.4, bodySize.Z * 0.32)),
			rootCf * CFrame.new(0, bodySize.Y * 0.05, bodySize.Z * 0.55),
			tint,
			false
		)
		weld(root, tail)
	end

	if def.rarity == "Secret" then
		local stripe = makePart(model, "Stripe", Vector3.new(bodySize.X * 1.04, math.max(0.16, bodySize.Y * 0.12), bodySize.Z * 1.04), rootCf, Color3.fromRGB(70, 255, 230), false)
		stripe.Material = Enum.Material.Neon
		stripe.CanQuery = false
		weld(root, stripe)
	elseif def.rarity == "Divine" then
		local band = makePart(model, "Band", Vector3.new(bodySize.X * 1.05, math.max(0.18, bodySize.Y * 0.1), bodySize.Z * 1.05), rootCf, Color3.fromRGB(255, 210, 80), false)
		band.Material = Enum.Material.Neon
		band.CanQuery = false
		weld(root, band)
	end

	local light = nil
	if def.glow or silhouette == "wisp" then
		light = Instance.new("PointLight")
		light.Color = rarity.color
		light.Range = 12
		light.Brightness = def.rarity == "Divine" and 2 or 0.8
		light.Parent = root
		if silhouette ~= "wisp" then
			local gem = makePart(
				model,
				"Gem",
				Vector3.new(0.45 * scale, 0.45 * scale, 0.45 * scale),
				rootCf * CFrame.new(0, bodySize.Y * 0.15, -bodySize.Z * 0.2),
				rarity.color,
				false
			)
			gem.Material = Enum.Material.Neon
			gem.CanQuery = false
			weld(root, gem)
		end
	end

	if rarity.order >= 4 then
		local highlight = Instance.new("Highlight")
		highlight.FillColor = rarity.color
		highlight.OutlineColor = rarity.color
		highlight.FillTransparency = 0.82
		highlight.OutlineTransparency = 0.2
		highlight.Parent = model
	end

	local foodDef = Worlds.foodById(world, def.food)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Tag"
	billboard.Size = UDim2.fromOffset(160, 76)
	billboard.StudsOffset = Vector3.new(0, bodySize.Y * 0.55 + 2.3, 0)
	billboard.MaxDistance = 90
	billboard.AlwaysOnTop = false
	billboard.Parent = root

	local function line(name, y, height, font, color)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, height)
		label.Font = font
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.45
		label.Parent = billboard
		return label
	end

	line("NameLabel", 0, 22, Enum.Font.GothamBold, Color3.new(1, 1, 1)).Text = def.name
	line("RarityLabel", 22, 18, Enum.Font.GothamBold, rarity.color).Text = def.rarity
	line("LovesLabel", 40, 16, Enum.Font.Gotham, Color3.fromRGB(255, 228, 170)).Text = "Loves " .. (foodDef and foodDef.name or "food")

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.fromOffset(18, 60)
	bar.Size = UDim2.new(1, -36, 0, 8)
	bar.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	bar.BorderSizePixel = 0
	bar.Parent = billboard
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = rarity.color
	fill.BorderSizePixel = 0
	fill.Parent = bar
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	model.PrimaryPart = root
	model:SetAttribute("World", world.id)
	model:SetAttribute("AnimalId", def.id)
	model:SetAttribute("Rarity", def.rarity)
	model:SetAttribute("Food", def.food)
	CollectionService:AddTag(model, "Animal")
	model.Parent = folder

	local bboxCf, bboxSize = model:GetBoundingBox()
	local bottom = bboxCf.Position.Y - bboxSize.Y / 2
	local extra = silhouette == "wisp" and 2.6 or 0
	model:TranslateBy(Vector3.new(0, world.surfaceY - bottom + 0.05 + extra, 0))
	model.WorldPivot = root.CFrame

	local parts = {}
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end

	return model, root, light, parts
end

local function clearModel(model)
	live[model] = nil
	model:Destroy()
end

local function spawnAnimal(world, index, pos, growth, ascended)
	local def = world.animals[index]
	local rarity = Rarities.byId[def.rarity]
	local model, root, light, parts = buildModel(world, def, rarity, pos, growth, ascended)
	local state = {
		model = model,
		root = root,
		worldId = world.id,
		index = index,
		animalId = def.id,
		rarityId = def.rarity,
		reaction = rarity.reaction,
		growth = growth,
		stage = stageFor(growth),
		ascended = ascended and true or false,
		pos = root.Position,
		groundY = root.Position.Y,
		facing = Vector3.new(0, 0, -1),
		target = root.Position,
		waitUntil = 0,
		reactUntil = 0,
		reactStart = 0,
		speed = def.speed or 8,
		roamCenter = world.roamCenter,
		roamRadius = world.roamRadius,
		phase = math.random() * 6,
		restColor = root.Color,
		silhouette = def.silhouette,
		light = light,
		restBrightness = light and light.Brightness or 0,
		parts = parts,
		highlight = model:FindFirstChildOfClass("Highlight"),
	}
	live[model] = state
	setGrowth(model, ascended and 100 or growth)
	return model
end

function Animals.react(model)
	local state = live[model]
	if not state then
		return
	end
	state.reactUntil = os.clock() + 1.2
	state.reactStart = os.clock()
end

function Animals.addGrowth(model, amount)
	local state = live[model]
	if not state then
		return nil
	end
	local world = Worlds.byId[state.worldId]
	local result = {
		pos = state.pos,
		worldId = state.worldId,
		animalId = state.animalId,
		rarityId = state.rarityId,
		evolved = false,
		ascendedNow = false,
		animalName = world.animals[state.index].name,
	}
	if state.ascended then
		Animals.react(model)
		result.ascended = true
		return result
	end

	state.growth = math.min(100, state.growth + amount)
	if state.growth >= 100 and state.index >= #world.animals then
		local position = state.pos
		local keep = state.index
		clearModel(model)
		local newModel = spawnAnimal(world, keep, position, 100, true)
		local born = live[newModel]
		result.ascendedNow = true
		result.pos = born.pos
		result.animalName = world.animals[keep].name
		result.rarityId = world.animals[keep].rarity
		Animals.react(newModel)
		burst(born.pos, Rarities.byId[result.rarityId].color)
		return result
	elseif state.growth >= 100 then
		local nextIndex = state.index + 1
		local nextDef = world.animals[nextIndex]
		local position = state.pos
		clearModel(model)
		local newModel = spawnAnimal(world, nextIndex, position, 0, false)
		local born = live[newModel]
		result.evolved = true
		result.animalName = nextDef.name
		result.rarityId = nextDef.rarity
		result.discover = world.id .. "/" .. nextDef.id
		result.pos = born.pos
		Animals.react(newModel)
		burst(born.pos, Rarities.byId[nextDef.rarity].color)
		return result
	end

	if stageFor(state.growth) ~= state.stage then
		local position = state.pos
		local keepGrowth = state.growth
		local keepIndex = state.index
		clearModel(model)
		local newModel = spawnAnimal(world, keepIndex, position, keepGrowth, false)
		local born = live[newModel]
		result.pos = born.pos
		result.animalName = world.animals[keepIndex].name
		Animals.react(newModel)
		return result
	end

	setGrowth(model, state.growth)
	Animals.react(model)
	return result
end

function Animals.get(model)
	return live[model]
end

function Animals.nearest(worldId, position, radius)
	local best = nil
	local bestDist = radius
	for model, state in pairs(live) do
		if state.worldId == worldId then
			local flat = (Vector3.new(state.pos.X, 0, state.pos.Z) - Vector3.new(position.X, 0, position.Z)).Magnitude
			if flat <= bestDist then
				bestDist = flat
				best = model
			end
		end
	end
	return best
end

function Animals.idsNear(worldId, position, radius)
	local keys = {}
	for _, state in pairs(live) do
		if state.worldId == worldId then
			local flat = (Vector3.new(state.pos.X, 0, state.pos.Z) - Vector3.new(position.X, 0, position.Z)).Magnitude
			if flat <= radius then
				table.insert(keys, worldId .. "/" .. state.animalId)
			end
		end
	end
	return keys
end

function Animals.spawnSecret(worldId)
	local existing = secrets[worldId]
	if existing and existing.Parent then
		return existing
	end
	local world = Worlds.byId[worldId]
	local origin = world.shrinePos or world.roamCenter
	local model = spawnAnimal(world, 7, origin + Vector3.new(0, 0, -8), 0, false)
	secrets[worldId] = model
	return model
end

local function step(dt)
	for _, state in pairs(live) do
		local now = os.clock()
		local reacting = now < state.reactUntil
		if not reacting then
			if now >= state.waitUntil then
				local delta = Vector3.new(state.target.X - state.pos.X, 0, state.target.Z - state.pos.Z)
				local distance = delta.Magnitude
				if distance < 1.6 then
					state.waitUntil = now + 0.45 + math.random() * 1.5
					local angle = math.random() * math.pi * 2
					local radius = math.random() * state.roamRadius
					state.target = state.roamCenter + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
				else
					local dir = delta.Unit
					local travel = math.min(distance, state.speed * dt)
					state.pos += Vector3.new(dir.X * travel, 0, dir.Z * travel)
					state.facing = dir
				end
			end
		end

		local yOff = 0
		local spin = 0
		local elapsed = now - state.reactStart
		if reacting then
			local kind = state.reaction
			if kind == "hop" then
				yOff = math.abs(math.sin(elapsed * 10)) * 2.2
			elseif kind == "bounce" then
				yOff = math.abs(math.sin(elapsed * 16)) * 3.3
			elseif kind == "spin" then
				spin = elapsed * 8
			elseif kind == "spiral" then
				spin = elapsed * 10
				yOff = math.abs(math.sin(elapsed * 8)) * 2.6
			elseif kind == "pulse" then
				yOff = math.sin(elapsed * 12) * 0.35
				if state.highlight then
					state.highlight.FillTransparency = 0.25 + math.abs(math.sin(elapsed * 10)) * 0.5
				end
			elseif kind == "shimmer" then
				state.root.Color = state.restColor:Lerp(Color3.new(1, 1, 1), (math.sin(elapsed * 18) + 1) / 2)
			elseif kind == "flicker" then
				local hidden = math.sin(elapsed * 26) > 0
				for _, piece in ipairs(state.parts) do
					piece.Transparency = hidden and 0.72 or 0
				end
			elseif kind == "beam" then
				yOff = math.abs(math.sin(elapsed * 8)) * 4
				if state.light then
					state.light.Brightness = state.restBrightness + 1.4 + math.sin(elapsed * 18) * 0.8
				end
			end
		else
			if state.root.Color ~= state.restColor then
				state.root.Color = state.restColor
			end
			for _, piece in ipairs(state.parts) do
				if piece.Transparency ~= 0 then
					piece.Transparency = 0
				end
			end
			if state.highlight and state.highlight.FillTransparency ~= 0.82 then
				state.highlight.FillTransparency = 0.82
			end
			if state.light and state.light.Brightness ~= state.restBrightness then
				state.light.Brightness = state.restBrightness
			end
		end

		if state.silhouette == "wisp" then
			yOff += math.sin(now * 2 + state.phase) * 0.65
		end

		local renderPos = Vector3.new(state.pos.X, state.groundY + yOff, state.pos.Z)
		local look = state.facing
		if look.Magnitude < 0.05 then
			look = Vector3.new(0, 0, -1)
		else
			look = Vector3.new(look.X, 0, look.Z)
			if look.Magnitude < 0.05 then
				look = Vector3.new(0, 0, -1)
			else
				look = look.Unit
			end
		end
		local cf = CFrame.lookAt(renderPos, renderPos + look)
		if spin ~= 0 then
			cf *= CFrame.Angles(0, spin, 0)
		end
		state.model:PivotTo(cf)
	end
end

function Animals.populate()
	folder = Instance.new("Folder")
	folder.Name = "Animals"
	folder.Parent = workspace
	local roster = { 1, 1, 1, 1, 2, 2, 3, 4 }
	for _, world in ipairs(Worlds.ordered) do
		local rng = Random.new(world.seed + 3)
		for _, index in ipairs(roster) do
			local angle = rng:NextNumber(0, math.pi * 2)
			local radius = rng:NextNumber(8, world.roamRadius * 0.82)
			local pos = world.roamCenter + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			spawnAnimal(world, index, pos, rng:NextNumber(0, 16), false)
		end
	end
	RunService.Heartbeat:Connect(step)
end

return Animals
