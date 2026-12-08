local RunService = game:GetService("RunService")

local Format = require(game.ReplicatedStorage.Shared.Format)
local PlayerData = require(script.Parent.PlayerData)

local Orbs = {}

local folder
local orbs = {}

local function billboard(part, amount, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 36)
	gui.StudsOffset = Vector3.new(0, 1.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 140
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.25
	label.Text = "+" .. Format.short(amount)
	label.Parent = gui
end

function Orbs.start()
	folder = Instance.new("Folder")
	folder.Name = "Orbs"
	folder.Parent = workspace
	RunService.Heartbeat:Connect(function(dt)
		for index = #orbs, 1, -1 do
			local orb = orbs[index]
			local player = orb.player
			if not player.Parent then
				orb.part:Destroy()
				table.remove(orbs, index)
				continue
			end
			local data = PlayerData.get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and data then
				local target = root.Position + Vector3.new(0, 2, 0)
				local delta = target - orb.pos
				local dist = delta.Magnitude
				local auto = data.upgrades.autoCollect >= 1
				local pull = dist < 7 or (auto and dist < 160)
				if pull then
					if dist < 2.4 then
						PlayerData.addCoins(player, orb.amount, true)
						orb.part:Destroy()
						table.remove(orbs, index)
						continue
					end
					local speed = auto and 78 or 32
					orb.pos += delta.Unit * math.min(dist, speed * dt)
				end
			end
			if os.clock() - orb.born > 16 then
				orb.part:Destroy()
				table.remove(orbs, index)
				continue
			end
			local bob = math.sin(os.clock() * 4 + index) * 0.35
			orb.part.CFrame = CFrame.new(orb.pos + Vector3.new(0, bob, 0))
		end
	end)
end

function Orbs.drop(player, amount, position, zone)
	if amount <= 0 then
		return
	end
	local part = Instance.new("Part")
	part.Name = "Coin"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1.25, 1.25, 1.25)
	part.Color = zone.color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	local pos = position + Vector3.new(0, 4.5, 0)
	part.CFrame = CFrame.new(pos)
	part.Parent = folder
	billboard(part, amount, zone.color)
	table.insert(orbs, {
		part = part,
		player = player,
		amount = amount,
		pos = pos,
		born = os.clock(),
	})
end

function Orbs.clear(player)
	for index = #orbs, 1, -1 do
		if orbs[index].player == player then
			orbs[index].part:Destroy()
			table.remove(orbs, index)
		end
	end
end

return Orbs
