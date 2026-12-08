local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Actions = {}

local remotes
local getMarker
local getFood

function Actions.start(remoteFolder, markerFn, foodFn)
	remotes = remoteFolder
	getMarker = markerFn
	getFood = foodFn
end

function Actions.throwAt(position)
	if not remotes or typeof(position) ~= "Vector3" then
		return
	end
	local foodId = getFood and getFood()
	if type(foodId) ~= "string" then
		return
	end
	remotes.Throw:FireServer(foodId, position, getMarker())
end

function Actions.throwNearest()
	local player = Players.LocalPlayer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local range = player:GetAttribute("Range") or 24
	local worldId = player:GetAttribute("World") or "GreenForest"
	local best = nil
	local bestDist = range
	for _, model in ipairs(CollectionService:GetTagged("Animal")) do
		if model:GetAttribute("World") == worldId then
			local part = model.PrimaryPart or model:FindFirstChild("Body")
			if part then
				local dist = (part.Position - root.Position).Magnitude
				if dist <= bestDist then
					bestDist = dist
					best = part.Position
				end
			end
		end
	end
	if not best then
		best = root.Position + root.CFrame.LookVector * math.min(range, 36)
	end
	Actions.throwAt(best)
end

return Actions
