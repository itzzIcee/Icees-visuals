local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Rarities = require(game.ReplicatedStorage.Shared.Rarities)

local PetsFollow = {}

local player = Players.LocalPlayer
local folder
local models = {}
local signature = ""

local function signatureOf(state)
	if not state or not state.equipped then
		return ""
	end
	return table.concat(state.equipped, ",")
end

local function clear()
	for _, model in ipairs(models) do
		model:Destroy()
	end
	table.clear(models)
end

local function build(state)
	clear()
	if not state then
		return
	end
	local byUid = {}
	for _, pet in ipairs(state.pets or {}) do
		byUid[pet.uid] = pet
	end
	for _, uid in ipairs(state.equipped or {}) do
		local pet = byUid[uid]
		if pet then
			local rarity = Rarities.byId[pet.rarity]
			local color = rarity and rarity.color or Color3.new(1, 1, 1)
			local model = Instance.new("Model")
			model.Name = pet.name
			local body = Instance.new("Part")
			body.Name = "Body"
			body.Size = Vector3.new(1.3, 1.05, 1.45)
			body.Color = color
			body.Material = Enum.Material.SmoothPlastic
			body.Anchored = true
			body.CanCollide = false
			body.CanQuery = false
			body.CanTouch = false
			body.Parent = model
			local eye = Instance.new("Part")
			eye.Size = Vector3.new(0.16, 0.16, 0.1)
			eye.Color = Color3.fromRGB(20, 20, 20)
			eye.Anchored = true
			eye.CanCollide = false
			eye.CanQuery = false
			eye.CFrame = body.CFrame * CFrame.new(-0.22, 0.12, -0.72)
			eye.Parent = model
			local eye2 = eye:Clone()
			eye2.CFrame = body.CFrame * CFrame.new(0.22, 0.12, -0.72)
			eye2.Parent = model
			model.PrimaryPart = body
			local billboard = Instance.new("BillboardGui")
			billboard.Size = UDim2.fromOffset(90, 28)
			billboard.StudsOffset = Vector3.new(0, 1.4, 0)
			billboard.AlwaysOnTop = false
			billboard.MaxDistance = 80
			billboard.Parent = body
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.TextColor3 = color
			label.TextStrokeTransparency = 0.4
			label.Text = pet.name
			label.Parent = billboard
			model.Parent = folder
			table.insert(models, model)
		end
	end
end

function PetsFollow.apply(state)
	local nextSignature = signatureOf(state)
	if nextSignature == signature then
		return
	end
	signature = nextSignature
	build(state)
end

function PetsFollow.start()
	folder = Instance.new("Folder")
	folder.Name = "ClientPets"
	folder.Parent = workspace
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local count = #models
		for index, model in ipairs(models) do
			local span = (count - 1) * 2.3
			local x = (index - 1) * 2.3 - span / 2
			local bob = math.sin(os.clock() * 3 + index) * 0.35
			model:PivotTo(root.CFrame * CFrame.new(x, 2.1 + bob, 4.6))
		end
	end)
end

return PetsFollow
