local Players = game:GetService("Players")
Players.CharacterAutoLoads = false

local Rarities = require(game.ReplicatedStorage.Shared.Rarities)
local Worlds = require(game.ReplicatedStorage.Shared.Worlds)
local Animals = require(script.Parent.Animals)
local Gameplay = require(script.Parent.Gameplay)
local MapBuilder = require(script.Parent.MapBuilder)
local Orbs = require(script.Parent.Orbs)
local PlayerData = require(script.Parent.PlayerData)

Worlds.validate(Rarities)
MapBuilder.build()
Animals.populate()
Orbs.start()
Gameplay.start()
PlayerData.start()

local function onCharacter(player, character)
	task.spawn(function()
		local root = character:WaitForChild("HumanoidRootPart", 8)
		if root and player.Parent then
			Gameplay.place(player)
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 22
			humanoid.Died:Connect(function()
				task.delay(1.2, function()
					if player.Parent then
						player:LoadCharacter()
					end
				end)
			end)
		end
	end)
end

local function onPlayer(player)
	local data = PlayerData.load(player)
	if not player.Parent then
		PlayerData.forget(player)
		return
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player:LoadCharacter()
	if data.rebirths == 0 and data.earned == 0 then
		task.delay(2, function()
			if player.Parent then
				Gameplay.toast(player, "Click an animal. Green on the bar is PERFECT.")
			end
		end)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.save(player)
	Orbs.clear(player)
	Gameplay.forget(player)
	PlayerData.forget(player)
end)

print("[Feed & Evolve] Ready. Throw food, hit PERFECT, grow the animals.")
