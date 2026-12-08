local ReplicatedStorage = game:GetService("ReplicatedStorage")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
local remoteFolder = ReplicatedStorage:WaitForChild("Remotes")

local Actions = require(script.Parent.Actions)
local Gui = require(script.Parent.Gui)
local PetsFollow = require(script.Parent.PetsFollow)
local Popups = require(script.Parent.Popups)
local ThrowInput = require(script.Parent.ThrowInput)
local TimingBar = require(script.Parent.TimingBar)
local WorldLook = require(script.Parent.WorldLook)

local remotes = {}
for _, name in ipairs({
	"Throw",
	"BuyUpgrade",
	"BuyEgg",
	"TogglePet",
	"ReleasePet",
	"Rebirth",
	"Travel",
	"Sync",
	"Fx",
	"OpenTab",
	"RequestSync",
}) do
	remotes[name] = remoteFolder:WaitForChild(name)
end

-- Shared is required by the modules; keep the wait so Rojo has replicated it.
if not sharedFolder:FindFirstChild("Worlds") then
	sharedFolder:WaitForChild("Worlds")
end

TimingBar.start()
Popups.start()
Gui.start(remotes)
Actions.start(remotes, TimingBar.getMarker, Gui.getSelected)
ThrowInput.start()
PetsFollow.start()
WorldLook.start()

remotes.Sync.OnClientEvent:Connect(function(snapshot)
	Gui.apply(snapshot)
	PetsFollow.apply(snapshot)
end)
remotes.Fx.OnClientEvent:Connect(function(payload)
	Popups.show(payload)
end)
remotes.OpenTab.OnClientEvent:Connect(function(tab)
	Gui.openTab(tab)
end)

remotes.RequestSync:FireServer()
