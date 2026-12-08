local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Format = require(game.ReplicatedStorage.Shared.Format)

local Popups = {}

local player = Players.LocalPlayer
local zoneTitle
local zoneAmount
local zoneSub
local zoneScale
local toastLabel
local card
local cardTitle
local cardSub
local feedToken = 0
local toastToken = 0
local cardToken = 0

local function fade(label, show)
	label.TextTransparency = show and 0 or 1
	label.TextStrokeTransparency = show and 0.35 or 1
end

function Popups.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Popups"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	zoneTitle = Instance.new("TextLabel")
	zoneTitle.AnchorPoint = Vector2.new(0.5, 0.5)
	zoneTitle.Position = UDim2.new(0.38, 0, 0.34, 0)
	zoneTitle.Size = UDim2.fromOffset(420, 72)
	zoneTitle.BackgroundTransparency = 1
	zoneTitle.Font = Enum.Font.GothamBold
	zoneTitle.TextSize = 64
	zoneTitle.Text = ""
	zoneTitle.TextTransparency = 1
	zoneTitle.TextStrokeTransparency = 1
	zoneTitle.Parent = gui
	zoneScale = Instance.new("UIScale")
	zoneScale.Parent = zoneTitle

	zoneAmount = zoneTitle:Clone()
	zoneAmount.Position = UDim2.new(0.38, 0, 0.43, 0)
	zoneAmount.Size = UDim2.fromOffset(280, 48)
	zoneAmount.TextSize = 40
	zoneAmount.Parent = gui

	zoneSub = zoneTitle:Clone()
	zoneSub.Position = UDim2.new(0.38, 0, 0.5, 0)
	zoneSub.Size = UDim2.fromOffset(420, 32)
	zoneSub.TextSize = 22
	zoneSub.Font = Enum.Font.GothamMedium
	zoneSub.Parent = gui

	toastLabel = Instance.new("TextLabel")
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Position = UDim2.new(0.38, 0, 0, 62)
	toastLabel.Size = UDim2.fromOffset(460, 32)
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 20
	toastLabel.TextColor3 = Color3.new(1, 1, 1)
	toastLabel.TextStrokeTransparency = 1
	toastLabel.TextTransparency = 1
	toastLabel.Parent = gui

	card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.38, 0, 0.4, 0)
	card.Size = UDim2.fromOffset(340, 110)
	card.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	card.BackgroundTransparency = 1
	card.BorderSizePixel = 0
	card.Parent = gui
	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 14)
	cardCorner.Parent = card
	cardTitle = Instance.new("TextLabel")
	cardTitle.BackgroundTransparency = 1
	cardTitle.Position = UDim2.fromOffset(16, 18)
	cardTitle.Size = UDim2.new(1, -32, 0, 36)
	cardTitle.Font = Enum.Font.GothamBold
	cardTitle.TextSize = 26
	cardTitle.TextXAlignment = Enum.TextXAlignment.Left
	cardTitle.TextTransparency = 1
	cardTitle.Parent = card
	cardSub = cardTitle:Clone()
	cardSub.Position = UDim2.fromOffset(16, 58)
	cardSub.TextSize = 18
	cardSub.Font = Enum.Font.GothamMedium
	cardSub.Parent = card
end

local function showFeed(payload)
	feedToken += 1
	local token = feedToken
	zoneTitle.Text = (payload.zone or "") .. "!"
	zoneTitle.TextColor3 = payload.color or Color3.new(1, 1, 1)
	zoneAmount.Text = "+" .. Format.short(payload.amount or 0)
	zoneAmount.TextColor3 = payload.color or Color3.new(1, 1, 1)
	if payload.evolved then
		zoneSub.Text = "Evolved into " .. tostring(payload.animalName)
	elseif payload.ascended then
		zoneSub.Text = tostring(payload.animalName) .. " ascended"
	elseif payload.loved then
		zoneSub.Text = "Loved it!"
	else
		zoneSub.Text = "Ate it"
	end
	zoneSub.TextColor3 = Color3.new(1, 1, 1)
	fade(zoneTitle, true)
	fade(zoneAmount, true)
	fade(zoneSub, true)
	zoneScale.Scale = 0.55
	TweenService:Create(zoneScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.9, function()
		if feedToken == token then
			fade(zoneTitle, false)
			fade(zoneAmount, false)
			fade(zoneSub, false)
		end
	end)
end

local function showToast(text)
	toastToken += 1
	local token = toastToken
	toastLabel.Text = text
	toastLabel.TextTransparency = 0
	toastLabel.TextStrokeTransparency = 0.4
	task.delay(1.7, function()
		if toastToken == token then
			toastLabel.TextTransparency = 1
			toastLabel.TextStrokeTransparency = 1
		end
	end)
end

local function showCard(title, subtitle, color)
	cardToken += 1
	local token = cardToken
	card.BackgroundTransparency = 0.08
	cardTitle.Text = title
	cardTitle.TextColor3 = color or Color3.new(1, 1, 1)
	cardTitle.TextTransparency = 0
	cardSub.Text = subtitle or ""
	cardSub.TextColor3 = Color3.fromRGB(230, 230, 235)
	cardSub.TextTransparency = 0
	task.delay(2.3, function()
		if cardToken == token then
			card.BackgroundTransparency = 1
			cardTitle.TextTransparency = 1
			cardSub.TextTransparency = 1
		end
	end)
end

function Popups.show(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.kind == "feed" then
		showFeed(payload)
	elseif payload.kind == "toast" then
		showToast(payload.text or "")
	elseif payload.kind == "hatch" then
		showCard(payload.name or "Pet", payload.rarity or "", payload.color)
	elseif payload.kind == "secret" then
		showCard(payload.text or "Secret found", "Secret", payload.color)
	end
end

return Popups
