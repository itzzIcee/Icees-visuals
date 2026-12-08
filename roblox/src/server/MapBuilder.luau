local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Format = require(game.ReplicatedStorage.Shared.Format)
local Worlds = require(game.ReplicatedStorage.Shared.Worlds)

local MapBuilder = {}

local spinners = {}

local function part(parent, size, cframe, color, material, name)
	local block = Instance.new("Part")
	block.Name = name or "Part"
	block.Anchored = true
	block.Size = size
	block.CFrame = cframe
	block.Color = color
	block.Material = material or Enum.Material.SmoothPlastic
	block.TopSurface = Enum.SurfaceType.Smooth
	block.BottomSurface = Enum.SurfaceType.Smooth
	block.Parent = parent
	return block
end

local function surfaceGui(host, text, face)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 32
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = Color3.fromRGB(32, 32, 36)
	label.Text = text
	label.Parent = gui
	return label
end

local function billboard(host, text, studsY)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 64)
	gui.StudsOffset = Vector3.new(0, studsY or 5, 0)
	gui.MaxDistance = 140
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.35
	label.Text = text
	label.Parent = gui
end

local function blocked(point, origin, shrine)
	local rel = point - origin
	if rel.X > 48 and math.abs(rel.Z) < 9 then
		return true
	end
	if rel.X < -48 and math.abs(rel.Z) < 14 then
		return true
	end
	if shrine and (Vector3.new(point.X, 0, point.Z) - Vector3.new(shrine.X, 0, shrine.Z)).Magnitude < 12 then
		return true
	end
	return false
end

local function scatter(rng, origin, count, minRadius, maxRadius, shrine)
	local points = {}
	local guard = 0
	while #points < count and guard < count * 12 do
		guard += 1
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(minRadius, maxRadius)
		local point = origin + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		if not blocked(point, origin, shrine) then
			table.insert(points, point)
		end
	end
	return points
end

local function tree(folder, xz, trunkColor, leafColor, height, leaf)
	local base = Vector3.new(xz.X, 1, xz.Z)
	part(folder, Vector3.new(2.2, height, 2.2), CFrame.new(base + Vector3.new(0, height / 2, 0)), trunkColor, Enum.Material.Wood, "Trunk")
	part(
		folder,
		Vector3.new(leaf, leaf * 0.72, leaf),
		CFrame.new(base + Vector3.new(0, height + leaf * 0.22, 0)),
		leafColor,
		Enum.Material.Grass,
		"Leaves"
	)
	part(
		folder,
		Vector3.new(leaf * 0.62, leaf * 0.5, leaf * 0.62),
		CFrame.new(base + Vector3.new(0, height + leaf * 0.62, 0)),
		leafColor,
		Enum.Material.Grass,
		"Leaves"
	)
end

local function rock(folder, xz, color, material, scale)
	local height = 2.2 * scale
	part(
		folder,
		Vector3.new(3.2 * scale, height, 2.6 * scale),
		CFrame.new(xz.X, 1 + height / 2, xz.Z) * CFrame.Angles(0, math.rad(xz.X), 0),
		color,
		material,
		"Rock"
	)
end

local function cactus(folder, xz, height)
	local base = Vector3.new(xz.X, 1, xz.Z)
	local green = Color3.fromRGB(74, 158, 78)
	part(folder, Vector3.new(2, height, 2), CFrame.new(base + Vector3.new(0, height / 2, 0)), green, Enum.Material.Grass, "Cactus")
	part(folder, Vector3.new(1.2, 2.4, 1.2), CFrame.new(base + Vector3.new(-1.6, height * 0.55, 0)), green, Enum.Material.Grass, "Cactus")
	part(folder, Vector3.new(1.6, 1.1, 1.1), CFrame.new(base + Vector3.new(-0.9, height * 0.62, 0)), green, Enum.Material.Grass, "Cactus")
	part(folder, Vector3.new(1.2, 2.8, 1.2), CFrame.new(base + Vector3.new(1.7, height * 0.48, 0)), green, Enum.Material.Grass, "Cactus")
end

local function crystal(folder, xz, color, height)
	local baseY = xz.Y
	if baseY < 0.5 then
		baseY = 1
	end
	local block = part(
		folder,
		Vector3.new(1.4, height, 1.4),
		CFrame.new(xz.X, baseY + height / 2, xz.Z) * CFrame.Angles(0, math.rad(height * 10), math.rad(8)),
		color,
		Enum.Material.Neon,
		"Crystal"
	)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 14
	light.Brightness = 1.4
	light.Parent = block
	return block
end

local function cane(folder, xz)
	local base = Vector3.new(xz.X, 1, xz.Z)
	for step = 0, 5 do
		local color = step % 2 == 0 and Color3.fromRGB(230, 50, 70) or Color3.fromRGB(245, 245, 245)
		part(folder, Vector3.new(1.3, 1.3, 1.3), CFrame.new(base + Vector3.new(0, 0.7 + step * 1.25, 0)), color, Enum.Material.SmoothPlastic, "Cane")
	end
	part(folder, Vector3.new(1.3, 1.3, 1.3), CFrame.new(base + Vector3.new(1.2, 0.7 + 5 * 1.25, 0)), Color3.fromRGB(245, 245, 245), Enum.Material.SmoothPlastic, "Cane")
end

local function stand(folder, xz, title, tab, accent)
	local base = Vector3.new(xz.X, 1, xz.Z)
	local wood = Color3.fromRGB(124, 84, 48)
	part(folder, Vector3.new(8, 1.1, 3.6), CFrame.new(base + Vector3.new(0, 2.3, 0)), wood, Enum.Material.Wood, title)
	for _, offset in ipairs({
		Vector3.new(-3.2, 1.05, -1.3),
		Vector3.new(3.2, 1.05, -1.3),
		Vector3.new(-3.2, 1.05, 1.3),
		Vector3.new(3.2, 1.05, 1.3),
	}) do
		part(folder, Vector3.new(0.55, 2.1, 0.55), CFrame.new(base + offset), wood, Enum.Material.Wood, "Leg")
	end
	local signPos = base + Vector3.new(0, 5.3, 0)
	local sign = part(
		folder,
		Vector3.new(7.2, 2.2, 0.45),
		CFrame.lookAt(signPos, signPos + Vector3.new(-1, 0, 0)),
		accent,
		Enum.Material.SmoothPlastic,
		title .. "Sign"
	)
	surfaceGui(sign, title, Enum.NormalId.Front)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = title
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt:SetAttribute("Tab", tab)
	prompt.Parent = sign
	CollectionService:AddTag(prompt, "TabPrompt")
end

local function portal(folder, xz, destinationId, text, color)
	local base = Vector3.new(xz.X, 1, xz.Z)
	local pad = part(folder, Vector3.new(12, 0.45, 12), CFrame.new(base + Vector3.new(0, 0.22, 0)), color, Enum.Material.Neon, "Portal")
	pad:SetAttribute("Destination", destinationId)
	CollectionService:AddTag(pad, "Portal")
	part(folder, Vector3.new(1.2, 7, 1.2), CFrame.new(base + Vector3.new(-4.5, 3.6, 0)), color, Enum.Material.Neon, "Pillar")
	part(folder, Vector3.new(1.2, 7, 1.2), CFrame.new(base + Vector3.new(4.5, 3.6, 0)), color, Enum.Material.Neon, "Pillar")
	part(folder, Vector3.new(10, 1.1, 1.2), CFrame.new(base + Vector3.new(0, 7.2, 0)), color, Enum.Material.Neon, "Lintel")
	billboard(pad, text, 8)
	return pad
end

local function shrine(folder, xz, worldId)
	local base = Vector3.new(xz.X, 1, xz.Z)
	local basePart = part(folder, Vector3.new(6, 1.2, 6), CFrame.new(base + Vector3.new(0, 0.6, 0)), Color3.fromRGB(40, 48, 56), Enum.Material.Slate, "ShrineBase")
	basePart:SetAttribute("World", worldId)
	CollectionService:AddTag(basePart, "Shrine")
	local gem = crystal(folder, base, Color3.fromRGB(70, 255, 230), 3.4)
	gem.Name = "Shrine"
	table.insert(spinners, gem)
	local light = gem:FindFirstChildOfClass("PointLight")
	if light then
		light.Range = 18
		light.Brightness = 2
	end
	return basePart
end

local function platforms(folder, origin)
	local colors = {
		Color3.fromRGB(255, 84, 84),
		Color3.fromRGB(255, 196, 48),
		Color3.fromRGB(72, 156, 255),
		Color3.fromRGB(186, 92, 255),
		Color3.fromRGB(60, 220, 150),
	}
	local start = origin + Vector3.new(-36, 0, 52)
	for index, color in ipairs(colors) do
		local height = 2 + (index % 3) * 2
		part(
			folder,
			Vector3.new(4, height, 4),
			CFrame.new(start + Vector3.new((index - 1) * 5, 1 + height / 2, 0)),
			color,
			Enum.Material.SmoothPlastic,
			"Platform"
		)
	end
end

local function path(folder, origin, color)
	for step = 1, 5 do
		part(
			folder,
			Vector3.new(6, 0.35, 4.5),
			CFrame.new(origin + Vector3.new(-68 + step * 8, 1.18, 0)),
			color,
			Enum.Material.Cobblestone,
			"Path"
		)
	end
	for step = 0, 3 do
		part(
			folder,
			Vector3.new(6, 0.35, 4.5),
			CFrame.new(origin + Vector3.new(58 + step * 8, 1.18, 0)),
			color,
			Enum.Material.Cobblestone,
			"Path"
		)
	end
end

local function walls(folder, origin, size)
	local half = size / 2
	local height = 22
	local thick = 2
	local specs = {
		{ Vector3.new(size + thick, height, thick), Vector3.new(0, height / 2, -half) },
		{ Vector3.new(size + thick, height, thick), Vector3.new(0, height / 2, half) },
		{ Vector3.new(thick, height, size + thick), Vector3.new(-half, height / 2, 0) },
		{ Vector3.new(thick, height, size + thick), Vector3.new(half, height / 2, 0) },
	}
	for _, spec in ipairs(specs) do
		local wall = part(folder, spec[1], CFrame.new(origin + spec[2]), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, "Wall")
		wall.Transparency = 1
		wall.CanCollide = true
	end
end

local function decorate(folder, world, rng, shrinePos)
	local origin = world.origin
	local biome = world.biome
	if biome == "forest" then
		for _, point in ipairs(scatter(rng, origin, 16, 62, 96, shrinePos)) do
			tree(folder, point, Color3.fromRGB(110, 74, 42), Color3.fromRGB(70, 170, 62), rng:NextNumber(7, 12), rng:NextNumber(5, 7))
		end
		for _, point in ipairs(scatter(rng, origin, 10, 12, 50, shrinePos)) do
			local flower = part(
				folder,
				Vector3.new(0.7, 1, 0.7),
				CFrame.new(point.X, 1.5, point.Z),
				Color3.fromRGB(rng:NextInteger(180, 255), rng:NextInteger(70, 180), rng:NextInteger(90, 220)),
				Enum.Material.SmoothPlastic,
				"Flower"
			)
			flower.CanCollide = false
		end
	elseif biome == "desert" then
		for _, point in ipairs(scatter(rng, origin, 12, 62, 96, shrinePos)) do
			cactus(folder, point, rng:NextNumber(6, 11))
		end
		for _, point in ipairs(scatter(rng, origin, 8, 64, 94, shrinePos)) do
			rock(folder, point, Color3.fromRGB(196, 150, 96), Enum.Material.Sandstone, rng:NextNumber(0.8, 1.6))
		end
	elseif biome == "ice" then
		for _, point in ipairs(scatter(rng, origin, 12, 62, 96, shrinePos)) do
			tree(folder, point, Color3.fromRGB(190, 210, 220), Color3.fromRGB(230, 245, 255), rng:NextNumber(6, 10), rng:NextNumber(4, 6))
		end
		for _, point in ipairs(scatter(rng, origin, 8, 64, 94, shrinePos)) do
			crystal(folder, point, Color3.fromRGB(160, 220, 255), rng:NextNumber(3, 6))
		end
	elseif biome == "jungle" then
		for _, point in ipairs(scatter(rng, origin, 18, 60, 96, shrinePos)) do
			tree(folder, point, Color3.fromRGB(86, 58, 32), Color3.fromRGB(30, 120, 48), rng:NextNumber(10, 16), rng:NextNumber(6, 9))
		end
		local pond = part(folder, Vector3.new(18, 0.4, 14), CFrame.new(origin + Vector3.new(20, 1.25, -24)), Color3.fromRGB(50, 140, 180), Enum.Material.Glass, "Pond")
		pond.Transparency = 0.35
		pond.CanCollide = false
	elseif biome == "volcano" then
		for _, point in ipairs(scatter(rng, origin, 10, 62, 96, shrinePos)) do
			rock(folder, point, Color3.fromRGB(48, 40, 40), Enum.Material.Basalt, rng:NextNumber(1, 2))
		end
		for index = 1, 4 do
			local angle = index * 1.4
			local lava = part(
				folder,
				Vector3.new(12, 0.35, 10),
				CFrame.new(origin + Vector3.new(math.cos(angle) * 34, 1.2, math.sin(angle) * 34)),
				Color3.fromRGB(255, 90, 20),
				Enum.Material.Neon,
				"Lava"
			)
			lava.CanCollide = false
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 120, 40)
			light.Range = 16
			light.Brightness = 1.6
			light.Parent = lava
		end
		part(folder, Vector3.new(16, 10, 16), CFrame.new(origin + Vector3.new(0, 6, -70)), Color3.fromRGB(36, 30, 30), Enum.Material.Basalt, "Cone")
	elseif biome == "candy" then
		for _, point in ipairs(scatter(rng, origin, 8, 64, 96, shrinePos)) do
			cane(folder, point)
		end
		for _, point in ipairs(scatter(rng, origin, 10, 62, 92, shrinePos)) do
			local gum = part(
				folder,
				Vector3.new(3, 2.2, 3),
				CFrame.new(point.X, 2.1, point.Z),
				Color3.fromRGB(rng:NextInteger(80, 255), rng:NextInteger(80, 220), rng:NextInteger(140, 255)),
				Enum.Material.SmoothPlastic,
				"Gumdrop"
			)
			gum.Shape = Enum.PartType.Ball
		end
	elseif biome == "space" then
		for _, point in ipairs(scatter(rng, origin, 10, 62, 96, shrinePos)) do
			crystal(folder, point, Color3.fromRGB(rng:NextInteger(80, 180), rng:NextInteger(80, 160), 255), rng:NextNumber(4, 8))
		end
		local ring = part(folder, Vector3.new(28, 0.6, 28), CFrame.new(origin + Vector3.new(0, 8, 0)) * CFrame.Angles(math.rad(70), 0, 0), Color3.fromRGB(180, 140, 255), Enum.Material.Neon, "Ring")
		ring.Shape = Enum.PartType.Cylinder
		table.insert(spinners, ring)
	elseif biome == "secret" then
		for _, point in ipairs(scatter(rng, origin, 12, 60, 96, shrinePos)) do
			local shard = crystal(folder, point + Vector3.new(0, rng:NextNumber(2, 8), 0), Color3.fromRGB(80, 255, 220), rng:NextNumber(3, 7))
			table.insert(spinners, shard)
		end
	end
end

local function guideSign(folder, origin)
	local pos = origin + Vector3.new(-62, 5.2, 26)
	local board = part(
		folder,
		Vector3.new(11, 6.5, 0.5),
		CFrame.lookAt(pos, pos + Vector3.new(-1, 0, -0.15)),
		Color3.fromRGB(255, 248, 230),
		Enum.Material.Wood,
		"Guide"
	)
	part(folder, Vector3.new(0.7, 5, 0.7), CFrame.new(origin + Vector3.new(-62, 2.5, 26)), Color3.fromRGB(110, 76, 46), Enum.Material.Wood, "Post")
	surfaceGui(board, "FEED & EVOLVE\nKlick ein Tier an.\nClick an animal to throw food.\nGreen bar = PERFECT", Enum.NormalId.Front)
end

function MapBuilder.build()
	local root = Instance.new("Folder")
	root.Name = "Map"
	root.Parent = workspace

	local effects = Instance.new("Folder")
	effects.Name = "Effects"
	effects.Parent = workspace

	for _, world in ipairs(Worlds.ordered) do
		local folder = Instance.new("Folder")
		folder.Name = world.id
		folder.Parent = root

		local origin = world.origin
		local size = 210
		local rng = Random.new(world.seed)
		world.surfaceY = 1
		world.roamCenter = origin
		world.roamRadius = 56
		world.spawn = origin + Vector3.new(-78, 6, 0)
		local shrinePos = origin + Vector3.new(64, 0, 74)
		world.shrinePos = shrinePos

		part(folder, Vector3.new(size, 12, size), CFrame.new(origin + Vector3.new(0, -6, 0)), world.dirt, Enum.Material.Ground, "Dirt")
		part(folder, Vector3.new(size, 1, size), CFrame.new(origin + Vector3.new(0, 0.5, 0)), world.grass, world.groundMaterial, "Ground")
		walls(folder, origin, size)

		local pad = Instance.new("SpawnLocation")
		pad.Name = "Spawn"
		pad.Size = Vector3.new(8, 1, 8)
		pad.Anchored = true
		pad.Neutral = true
		pad.Duration = 0
		pad.Color = world.grass
		pad.Material = world.groundMaterial
		pad.CFrame = CFrame.new(origin + Vector3.new(-78, 1.5, 0))
		pad.Enabled = world.order == 1
		pad.Parent = folder
		world.spawnPad = pad

		guideSign(folder, origin)
		stand(folder, origin + Vector3.new(-58, 0, -28), "UPGRADES", "upgrades", Color3.fromRGB(255, 214, 90))
		stand(folder, origin + Vector3.new(-46, 0, -28), "EGGS", "pets", Color3.fromRGB(255, 176, 214))
		platforms(folder, origin)
		path(folder, origin, Color3.fromRGB(140, 140, 148))
		decorate(folder, world, rng, shrinePos)

		shrine(folder, shrinePos, world.id)

		local nextWorld = Worlds.ordered[world.order + 1]
		if nextWorld then
			local cost = nextWorld.unlockCost > 0 and ("\n" .. Format.short(nextWorld.unlockCost) .. " coins") or ""
			portal(folder, origin + Vector3.new(90, 0, 0), nextWorld.id, nextWorld.name .. cost, Color3.fromRGB(80, 210, 255))
		end
		local prevWorld = Worlds.ordered[world.order - 1]
		if prevWorld then
			portal(folder, origin + Vector3.new(-90, 0, 36), prevWorld.id, prevWorld.name .. "\nback", Color3.fromRGB(170, 150, 255))
		end
	end

	RunService.Heartbeat:Connect(function(dt)
		for _, block in ipairs(spinners) do
			if block.Parent then
				block.CFrame = block.CFrame * CFrame.Angles(0, dt * 0.8, 0)
			end
		end
	end)

	workspace.FallenPartsDestroyHeight = -80
	return true
end

return MapBuilder
