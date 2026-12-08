local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Timing = require(game.ReplicatedStorage.Shared.Timing)

local TimingBar = {}

local player = Players.LocalPlayer
local marker = 0
local direction = 1
local PERIOD = 1.05
local lastLuck = -1
local markerFrame
local bandFolder

local function corner(parent, radius)
	local ui = Instance.new("UICorner")
	ui.CornerRadius = UDim.new(0, radius)
	ui.Parent = parent
end

local function redrawBands()
	local luck = player:GetAttribute("Luck") or 0
	if luck == lastLuck then
		return
	end
	lastLuck = luck
	for _, child in ipairs(bandFolder:GetChildren()) do
		if child.Name ~= "Marker" then
			child:Destroy()
		end
	end
	for _, band in ipairs(Timing.bands(luck)) do
		local slice = Instance.new("Frame")
		slice.Name = band.id
		slice.BorderSizePixel = 0
		slice.BackgroundColor3 = band.color
		slice.Position = UDim2.fromScale(0, 1 - band.max)
		slice.Size = UDim2.fromScale(1, math.max(0.02, band.max - band.min))
		slice.Parent = bandFolder
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(20, 20, 20)
		label.Text = band.id
		label.Parent = slice
	end
end

function TimingBar.getMarker()
	return marker
end

function TimingBar.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TimingBar"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local holder = Instance.new("Frame")
	holder.Name = "Gauge"
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, 14, 0.48, 0)
	holder.Size = UDim2.fromOffset(46, 280)
	holder.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	holder.BorderSizePixel = 0
	holder:SetAttribute("BlockThrow", true)
	holder.Parent = gui
	corner(holder, 12)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Transparency = 0.65
	stroke.Thickness = 1.5
	stroke.Parent = holder

	bandFolder = Instance.new("Frame")
	bandFolder.Name = "Bands"
	bandFolder.Position = UDim2.fromOffset(6, 8)
	bandFolder.Size = UDim2.new(1, -12, 1, -16)
	bandFolder.BackgroundTransparency = 1
	bandFolder.ClipsDescendants = false
	bandFolder.Parent = holder
	corner(bandFolder, 8)

	markerFrame = Instance.new("Frame")
	markerFrame.Name = "Marker"
	markerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	markerFrame.Size = UDim2.new(1, 16, 0, 6)
	markerFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	markerFrame.BorderSizePixel = 0
	markerFrame.ZIndex = 5
	markerFrame.Parent = bandFolder
	corner(markerFrame, 3)

	redrawBands()
	player:GetAttributeChangedSignal("Luck"):Connect(redrawBands)

	RunService.RenderStepped:Connect(function(dt)
		marker += direction * dt / PERIOD
		if marker >= 1 then
			marker = 1
			direction = -1
		elseif marker <= 0 then
			marker = 0
			direction = 1
		end
		redrawBands()
		markerFrame.Position = UDim2.fromScale(0.5, 1 - marker)
	end)
end

return TimingBar
