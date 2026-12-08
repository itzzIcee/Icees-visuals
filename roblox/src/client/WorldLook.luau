local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Worlds = require(game.ReplicatedStorage.Shared.Worlds)

local WorldLook = {}

local player = Players.LocalPlayer

local function apply()
	local world = Worlds.byId[player:GetAttribute("World") or "GreenForest"]
	if not world then
		return
	end
	for key, value in pairs(world.lighting) do
		Lighting[key] = value
	end
end

function WorldLook.start()
	apply()
	player:GetAttributeChangedSignal("World"):Connect(apply)
	task.delay(1, apply)
	task.delay(3, apply)
end

return WorldLook
