local Players = game:GetService("Players")

local Actions = require(script.Parent.Actions)
local Config = require(game.ReplicatedStorage.Shared.Config)
local Format = require(game.ReplicatedStorage.Shared.Format)
local Pets = require(game.ReplicatedStorage.Shared.Pets)
local Rarities = require(game.ReplicatedStorage.Shared.Rarities)
local Upgrades = require(game.ReplicatedStorage.Shared.Upgrades)
local Worlds = require(game.ReplicatedStorage.Shared.Worlds)

local Gui = {}

local player = Players.LocalPlayer
local state = nil
local selectedId = nil
local remotes
local hud = {}
local tabs = {}
local tabButtons = {}
local upgradeRows = {}
local foodRow
local foodButtons = {}
local seenWorld

local COL = {
	bg = Color3.fromRGB(18, 22, 32),
	card = Color3.fromRGB(36, 44, 62),
	good = Color3.fromRGB(64, 186, 96),
	gold = Color3.fromRGB(255, 198, 64),
	muted = Color3.fromRGB(168, 176, 190),
	text = Color3.fromRGB(245, 247, 252),
	bad = Color3.fromRGB(78, 84, 98),
}

local function corner(parent, radius)
	local ui = Instance.new("UICorner")
	ui.CornerRadius = UDim.new(0, radius or 10)
	ui.Parent = parent
	return ui
end

local function label(parent, text, size, position)
	local ui = Instance.new("TextLabel")
	ui.BackgroundTransparency = 1
	ui.Font = Enum.Font.GothamMedium
	ui.TextSize = 15
	ui.TextColor3 = COL.text
	ui.TextXAlignment = Enum.TextXAlignment.Left
	ui.TextYAlignment = Enum.TextYAlignment.Center
	ui.Text = text
	ui.Size = size
	ui.Position = position
	ui.Parent = parent
	return ui
end

local function button(parent, text, color)
	local ui = Instance.new("TextButton")
	ui.AutoButtonColor = true
	ui.Font = Enum.Font.GothamBold
	ui.TextSize = 14
	ui.TextColor3 = Color3.new(1, 1, 1)
	ui.BackgroundColor3 = color or COL.good
	ui.Text = text
	ui.BorderSizePixel = 0
	ui.Parent = parent
	corner(ui, 8)
	return ui
end

local function scroll(parent)
	local frame = Instance.new("ScrollingFrame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ScrollBarThickness = 5
	frame.CanvasSize = UDim2.new()
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = frame
	return frame
end

local function clearChildren(frame)
	for _, child in ipairs(frame:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function currentWorld()
	return Worlds.byId[player:GetAttribute("World") or "GreenForest"] or Worlds.ordered[1]
end

local function coins()
	return player:GetAttribute("Coins") or 0
end

function Gui.getSelected()
	return selectedId
end

local function highlightFoods()
	for _, entry in ipairs(foodButtons) do
		entry.stroke.Thickness = entry.id == selectedId and 2.5 or 0
		entry.stroke.Color = Color3.new(1, 1, 1)
	end
end

local function rebuildFoods()
	local world = currentWorld()
	clearChildren(foodRow)
	table.clear(foodButtons)
	local throw = button(foodRow, "THROW", COL.gold)
	throw.Size = UDim2.fromOffset(84, 58)
	throw.TextColor3 = Color3.fromRGB(30, 30, 30)
	throw.LayoutOrder = 0
	throw.MouseButton1Click:Connect(function()
		Actions.throwNearest()
	end)
	local valid = false
	for index, food in ipairs(world.foods) do
		if food.id == selectedId then
			valid = true
		end
		local chip = button(foodRow, food.name, food.color)
		chip.Size = UDim2.fromOffset(92, 58)
		chip.TextSize = 13
		chip.TextWrapped = true
		chip.LayoutOrder = index
		local luminance = food.color.R * 0.299 + food.color.G * 0.587 + food.color.B * 0.114
		chip.TextColor3 = luminance > 0.62 and Color3.fromRGB(24, 24, 28) or Color3.new(1, 1, 1)
		chip.TextStrokeTransparency = 0.55
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 0
		stroke.Parent = chip
		chip.MouseButton1Click:Connect(function()
			selectedId = food.id
			highlightFoods()
		end)
		table.insert(foodButtons, { id = food.id, stroke = stroke })
	end
	if not valid then
		selectedId = world.foods[1].id
	end
	highlightFoods()
	seenWorld = world.id
end

function Gui.selectSlot(index)
	local world = currentWorld()
	local food = world.foods[index]
	if not food then
		return
	end
	selectedId = food.id
	highlightFoods()
end

local function refreshHud()
	local world = currentWorld()
	hud.coins.Text = Format.short(coins()) .. " coins"
	hud.rebirths.Text = tostring(player:GetAttribute("Rebirths") or 0) .. " rebirths"
	hud.world.Text = world.name
	hud.pouch.Text = tostring(player:GetAttribute("Food") or 0) .. "/" .. tostring(player:GetAttribute("FoodCap") or 0) .. " food"
	local rebirths = player:GetAttribute("Rebirths") or 0
	local coinLevel = state and state.upgrades and state.upgrades.coins or 0
	local pet = state and Config.petMultiplier(state) or 1
	local mult = Config.coinUpgrade(coinLevel) * Config.rebirthMultiplier(rebirths) * pet
	hud.bonus.Text = string.format("x%.2f", mult)
	hud.found.Text = tostring(player:GetAttribute("Discovered") or 0) .. "/" .. tostring(Worlds.animalTotal)
	local earned = player:GetAttribute("Earned") or 0
	local cost = Config.rebirthCost(rebirths)
	hud.rebirth.Text = "Rebirth\n" .. Format.short(earned) .. " / " .. Format.short(cost)
	hud.rebirth.BackgroundColor3 = earned >= cost and COL.gold or COL.bad
	hud.rebirth.TextColor3 = earned >= cost and Color3.fromRGB(30, 30, 30) or Color3.new(1, 1, 1)
	if seenWorld ~= world.id then
		rebuildFoods()
	end
end

local function refreshUpgrades()
	local purse = coins()
	for _, row in ipairs(upgradeRows) do
		local level = state and state.upgrades and state.upgrades[row.id] or 0
		local def = row.def
		row.level.Text = "Lv " .. level .. "/" .. def.max .. "  ·  " .. def.desc
		local cost = Upgrades.cost(row.id, level)
		if not cost then
			row.buy.Text = "MAX"
			row.buy.BackgroundColor3 = COL.bad
			row.buy.AutoButtonColor = false
		else
			row.buy.Text = Format.short(cost)
			row.buy.BackgroundColor3 = purse >= cost and COL.good or COL.bad
			row.buy.AutoButtonColor = true
		end
	end
end

local function highestOrder()
	local highest = 1
	if state and state.unlocked then
		for id, on in pairs(state.unlocked) do
			local world = Worlds.byId[id]
			if on and world then
				highest = math.max(highest, world.order)
			end
		end
	end
	return highest
end

local function refreshWorlds()
	local here = player:GetAttribute("World")
	local purse = coins()
	local highest = highestOrder()
	for _, row in ipairs(hud.worldRows) do
		local world = row.world
		local unlocked = state and state.unlocked and state.unlocked[world.id]
		local nextOne = world.order == highest + 1
		if unlocked then
			row.button.Text = world.name .. "   pay " .. string.format("x%g", world.pay)
			row.button.BackgroundColor3 = world.id == here and COL.good or COL.card
		elseif nextOne then
			row.button.Text = "Unlock " .. world.name .. "  " .. Format.short(world.unlockCost)
			row.button.BackgroundColor3 = purse >= world.unlockCost and COL.gold or COL.bad
		else
			row.button.Text = world.name .. "  locked"
			row.button.BackgroundColor3 = COL.bad
		end
		row.button.TextColor3 = Color3.new(1, 1, 1)
	end
end

local function refreshEggs()
	local luck = player:GetAttribute("Luck") or 0
	local purse = coins()
	for _, row in ipairs(hud.eggRows) do
			local rows, total = Pets.weights(luck, row.egg.bias)
		local divineWeight = 0
		for _, entry in ipairs(rows) do
			if entry.id == "Divine" then
				divineWeight = entry.weight
			end
		end
		row.odds.Text = "Divine  " .. Format.oneIn(total, divineWeight)
		row.buy.Text = Format.short(row.egg.cost)
		row.buy.BackgroundColor3 = purse >= row.egg.cost and COL.good or COL.bad
	end
	if hud.petHeader then
		local equipped = state and state.equipped and #state.equipped or 0
		hud.petHeader.Text = "Equipped " .. equipped .. "/" .. Pets.MAX_EQUIPPED .. "  ·  pets boost coins"
	end
end

local function refreshPets()
	clearChildren(hud.petList)
	refreshEggs()
	if not state or #state.pets == 0 then
		local empty = label(hud.petList, "No pets yet. Buy an egg.", UDim2.new(1, 0, 0, 28), UDim2.new())
		empty.TextColor3 = COL.muted
		return
	end
	local equipped = {}
	for _, uid in ipairs(state.equipped or {}) do
		equipped[uid] = true
	end
	for _, pet in ipairs(state.pets) do
		local rarity = Rarities.byId[pet.rarity]
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 58)
		row.BackgroundColor3 = COL.card
		row.BorderSizePixel = 0
		row.Parent = hud.petList
		corner(row, 8)
		local name = label(row, pet.name, UDim2.new(1, -150, 0, 22), UDim2.fromOffset(8, 6))
		name.Font = Enum.Font.GothamBold
		name.TextColor3 = rarity and rarity.color or COL.text
		local boost = rarity and math.floor(rarity.petBoost * 100 + 0.5) or 0
		local sub = label(row, (pet.rarity or "") .. "  +" .. boost .. "% coins", UDim2.new(1, -150, 0, 18), UDim2.fromOffset(8, 30))
		sub.TextSize = 13
		sub.TextColor3 = COL.muted
		local equip = button(row, equipped[pet.uid] and "Unequip" or "Equip", equipped[pet.uid] and COL.gold or COL.good)
		equip.Size = UDim2.fromOffset(74, 26)
		equip.Position = UDim2.new(1, -146, 0, 8)
		equip.TextSize = 12
		if equipped[pet.uid] then
			equip.TextColor3 = Color3.fromRGB(30, 30, 30)
		end
		equip.MouseButton1Click:Connect(function()
			remotes.TogglePet:FireServer(pet.uid)
		end)
		local release = button(row, "Release", Color3.fromRGB(150, 64, 64))
		release.Size = UDim2.fromOffset(64, 22)
		release.Position = UDim2.new(1, -146, 0, 34)
		release.TextSize = 11
		release.MouseButton1Click:Connect(function()
			remotes.ReleasePet:FireServer(pet.uid)
		end)
	end
end

local function foodName(world, foodId)
	local food = Worlds.foodById(world, foodId)
	return food and food.name or foodId
end

local function refreshIndex()
	clearChildren(hud.indexList)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	for _, world in ipairs(Worlds.ordered) do
		local header = label(hud.indexList, world.name, UDim2.new(1, 0, 0, 22), UDim2.new())
		header.Font = Enum.Font.GothamBold
		local found = 0
		for _, animal in ipairs(world.animals) do
			if state and state.discovered and state.discovered[world.id .. "/" .. animal.id] then
				found += 1
			end
		end
		header.LayoutOrder = nextOrder()
		header.Text = world.name .. "  " .. found .. "/8"
		for _, animal in ipairs(world.animals) do
			local rarity = Rarities.byId[animal.rarity]
			local known = state and state.discovered and state.discovered[world.id .. "/" .. animal.id]
			local text
			if known then
				text = animal.name .. "  ·  " .. animal.rarity .. "  ·  " .. foodName(world, animal.food)
			elseif animal.rarity == "Secret" and not (state and state.secrets and state.secrets[world.id]) then
				text = "Secret  ·  " .. world.hint
			else
				text = "???  ·  " .. animal.rarity
			end
			local row = label(hud.indexList, text, UDim2.new(1, 0, 0, known and 18 or 32), UDim2.new())
			row.LayoutOrder = nextOrder()
			row.TextWrapped = true
			row.TextSize = 13
			row.TextColor3 = known and (rarity and rarity.color or COL.text) or COL.muted
		end
	end
end

function Gui.openTab(name)
	if not tabs[name] then
		name = "upgrades"
	end
	for id, frame in pairs(tabs) do
		frame.Visible = id == name
	end
	for id, chip in pairs(tabButtons) do
		chip.BackgroundColor3 = id == name and COL.good or COL.card
	end
end

function Gui.apply(nextState)
	state = nextState
	refreshHud()
	refreshUpgrades()
	refreshWorlds()
	refreshPets()
	refreshIndex()
end

function Gui.start(remoteMap)
	remotes = remoteMap
	local gui = Instance.new("ScreenGui")
	gui.Name = "FeedUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 6
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local top = Instance.new("Frame")
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.36, 0, 0, 10)
	top.Size = UDim2.fromOffset(560, 44)
	top.BackgroundColor3 = COL.bg
	top.BackgroundTransparency = 0.08
	top.BorderSizePixel = 0
	top:SetAttribute("BlockThrow", true)
	top.Parent = gui
	corner(top, 12)
	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	topLayout.Padding = UDim.new(0, 10)
	topLayout.Parent = top
	local topPad = Instance.new("UIPadding")
	topPad.PaddingLeft = UDim.new(0, 12)
	topPad.PaddingRight = UDim.new(0, 12)
	topPad.Parent = top

	local statOrder = 0
	local function stat(width)
		statOrder += 1
		local text = label(top, "", UDim2.fromOffset(width, 28), UDim2.new())
		text.Font = Enum.Font.GothamBold
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.LayoutOrder = statOrder
		return text
	end
	hud.coins = stat(90)
	hud.rebirths = stat(90)
	hud.world = stat(130)
	hud.pouch = stat(80)
	hud.bonus = stat(60)
	hud.found = stat(60)

	hud.rebirth = button(gui, "Rebirth", COL.bad)
	hud.rebirth.AnchorPoint = Vector2.new(1, 0)
	hud.rebirth.Position = UDim2.new(1, -12, 0, 10)
	hud.rebirth.Size = UDim2.fromOffset(150, 44)
	hud.rebirth.TextSize = 14
	hud.rebirth:SetAttribute("BlockThrow", true)
	hud.rebirth.MouseButton1Click:Connect(function()
		remotes.Rebirth:FireServer()
	end)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -12, 0, 62)
	panel.Size = UDim2.new(0, 300, 1, -154)
	panel.BackgroundColor3 = COL.bg
	panel.BackgroundTransparency = 0.06
	panel.BorderSizePixel = 0
	panel:SetAttribute("BlockThrow", true)
	panel.Parent = gui
	corner(panel, 14)

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -12, 0, 32)
	tabRow.Position = UDim2.fromOffset(6, 8)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = panel
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = tabRow

	local content = Instance.new("Frame")
	content.Position = UDim2.fromOffset(0, 44)
	content.Size = UDim2.new(1, 0, 1, -44)
	content.BackgroundTransparency = 1
	content.Parent = panel

	local function addTab(id, title, order)
		local chip = button(tabRow, title, COL.card)
		chip.Size = UDim2.fromOffset(66, 30)
		chip.LayoutOrder = order
		chip.TextSize = 12
		chip.MouseButton1Click:Connect(function()
			Gui.openTab(id)
		end)
		tabButtons[id] = chip
		local page = Instance.new("Frame")
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.Visible = false
		page.Parent = content
		tabs[id] = page
		return page
	end

	local upgradePage = addTab("upgrades", "Upgrades", 1)
	local petPage = addTab("pets", "Pets", 2)
	local worldPage = addTab("worlds", "Worlds", 3)
	local indexPage = addTab("index", "Index", 4)

	local upgradeScroll = scroll(upgradePage)
	for index, def in ipairs(Upgrades.ordered) do
		local row = Instance.new("Frame")
		row.LayoutOrder = index
		row.Size = UDim2.new(1, 0, 0, 58)
		row.BackgroundColor3 = COL.card
		row.BorderSizePixel = 0
		row.Parent = upgradeScroll
		corner(row, 8)
		local name = label(row, def.name, UDim2.new(1, -90, 0, 22), UDim2.fromOffset(8, 6))
		name.Font = Enum.Font.GothamBold
		local level = label(row, "", UDim2.new(1, -90, 0, 20), UDim2.fromOffset(8, 30))
		level.TextSize = 12
		level.TextColor3 = COL.muted
		level.TextTruncate = Enum.TextTruncate.AtEnd
		local buy = button(row, "", COL.good)
		buy.Size = UDim2.fromOffset(72, 32)
		buy.Position = UDim2.new(1, -80, 0.5, -16)
		buy.MouseButton1Click:Connect(function()
			remotes.BuyUpgrade:FireServer(def.id)
		end)
		table.insert(upgradeRows, { id = def.id, def = def, level = level, buy = buy })
	end

	local petScroll = scroll(petPage)
	hud.petHeader = label(petScroll, "", UDim2.new(1, 0, 0, 22), UDim2.new())
	hud.petHeader.TextColor3 = COL.muted
	hud.petHeader.LayoutOrder = 0
	hud.eggRows = {}
	for index, egg in ipairs(Pets.eggs) do
		local row = Instance.new("Frame")
		row.LayoutOrder = index
		row.Size = UDim2.new(1, 0, 0, 58)
		row.BackgroundColor3 = COL.card
		row.BorderSizePixel = 0
		row.Parent = petScroll
		corner(row, 8)
		local name = label(row, egg.name, UDim2.new(1, -90, 0, 22), UDim2.fromOffset(8, 6))
		name.Font = Enum.Font.GothamBold
		local odds = label(row, "", UDim2.new(1, -90, 0, 18), UDim2.fromOffset(8, 30))
		odds.TextSize = 12
		odds.TextColor3 = Rarities.byId.Divine.color
		local buy = button(row, "", COL.good)
		buy.Size = UDim2.fromOffset(72, 32)
		buy.Position = UDim2.new(1, -80, 0.5, -16)
		buy.MouseButton1Click:Connect(function()
			remotes.BuyEgg:FireServer(egg.id)
		end)
		table.insert(hud.eggRows, { egg = egg, odds = odds, buy = buy })
	end
	hud.petList = Instance.new("Frame")
	hud.petList.LayoutOrder = 20
	hud.petList.BackgroundTransparency = 1
	hud.petList.Size = UDim2.new(1, 0, 0, 0)
	hud.petList.AutomaticSize = Enum.AutomaticSize.Y
	hud.petList.Parent = petScroll
	local petLayout = Instance.new("UIListLayout")
	petLayout.Padding = UDim.new(0, 6)
	petLayout.Parent = hud.petList

	local worldScroll = scroll(worldPage)
	hud.worldRows = {}
	for index, world in ipairs(Worlds.ordered) do
		local travel = button(worldScroll, world.name, COL.card)
		travel.LayoutOrder = index
		travel.Size = UDim2.new(1, 0, 0, 40)
		travel.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.Parent = travel
		travel.MouseButton1Click:Connect(function()
			remotes.Travel:FireServer(world.id)
		end)
		table.insert(hud.worldRows, { world = world, button = travel })
	end

	hud.indexList = scroll(indexPage)

	foodRow = Instance.new("ScrollingFrame")
	foodRow.AnchorPoint = Vector2.new(0, 1)
	foodRow.Position = UDim2.new(0, 70, 1, -12)
	foodRow.Size = UDim2.new(1, -390, 0, 70)
	foodRow.BackgroundTransparency = 1
	foodRow.BorderSizePixel = 0
	foodRow.ScrollBarThickness = 4
	foodRow.ScrollingDirection = Enum.ScrollingDirection.X
	foodRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	foodRow.CanvasSize = UDim2.new()
	foodRow:SetAttribute("BlockThrow", true)
	foodRow.Parent = gui
	local foodLayout = Instance.new("UIListLayout")
	foodLayout.FillDirection = Enum.FillDirection.Horizontal
	foodLayout.Padding = UDim.new(0, 6)
	foodLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	foodLayout.SortOrder = Enum.SortOrder.LayoutOrder
	foodLayout.Parent = foodRow

	rebuildFoods()
	Gui.openTab("upgrades")
	refreshHud()
	refreshUpgrades()
	refreshWorlds()
	refreshEggs()

	local function onStat()
		refreshHud()
		refreshUpgrades()
		refreshWorlds()
		refreshEggs()
	end
	for _, attribute in ipairs({ "Coins", "Earned", "Rebirths", "Food", "FoodCap", "World", "Luck", "Discovered" }) do
		player:GetAttributeChangedSignal(attribute):Connect(onStat)
	end
end

return Gui
