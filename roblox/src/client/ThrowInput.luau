local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Actions = require(script.Parent.Actions)
local Gui = require(script.Parent.Gui)

local ThrowInput = {}

local player = Players.LocalPlayer

local KEYS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7,
	[Enum.KeyCode.Eight] = 8,
}

local function blocked(x, y)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return false
	end
	for _, object in ipairs(gui:GetGuiObjectsAtPosition(x, y)) do
		local cursor = object
		while cursor and cursor ~= gui do
			if cursor:IsA("GuiButton") or cursor:GetAttribute("BlockThrow") then
				return true
			end
			cursor = cursor.Parent
		end
	end
	return false
end

local function pointFromScreen(x, y)
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	for _, name in ipairs({ "Effects", "Orbs", "ClientPets" }) do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(exclude, folder)
		end
	end
	params.FilterDescendantsInstances = exclude
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 900, params)
	if hit then
		local node = hit.Instance
		while node and node ~= workspace do
			if CollectionService:HasTag(node, "Animal") then
				local part = node.PrimaryPart or node:FindFirstChild("Body")
				if part then
					return part.Position
				end
			end
			node = node.Parent
		end
		return hit.Position
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		return root.Position + camera.CFrame.LookVector * (player:GetAttribute("Range") or 24)
	end
	return nil
end

function ThrowInput.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local slot = KEYS[input.KeyCode]
		if slot then
			Gui.selectSlot(slot)
			return
		end
		local x, y
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local location = UserInputService:GetMouseLocation()
			x, y = location.X, location.Y
		elseif input.UserInputType == Enum.UserInputType.Touch then
			x, y = input.Position.X, input.Position.Y
		else
			return
		end
		if blocked(x, y) then
			return
		end
		local point = pointFromScreen(x, y)
		if point then
			Actions.throwAt(point)
		end
	end)
end

return ThrowInput
