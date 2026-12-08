local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"
folder.Parent = ReplicatedStorage

local function event(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	Remotes[name] = remote
	return remote
end

event("Throw")
event("BuyUpgrade")
event("BuyEgg")
event("TogglePet")
event("ReleasePet")
event("Rebirth")
event("Travel")
event("Sync")
event("Fx")
event("OpenTab")
event("RequestSync")

return Remotes
