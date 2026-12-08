local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()
local FOLDER_NAME = "Remotes"

local Remotes = {}

local function getFolder(): Folder
	if IS_SERVER then
		local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end
		return folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME)
end

local function getOrCreate(className: string, name: string): Instance
	local folder = getFolder()
	if IS_SERVER then
		local existing = folder:FindFirstChild(name)
		if existing then
			return existing
		end
		local created = Instance.new(className)
		created.Name = name
		created.Parent = folder
		return created
	end
	return folder:WaitForChild(name)
end

function Remotes.Event(name: string): RemoteEvent
	return getOrCreate("RemoteEvent", name) :: RemoteEvent
end

function Remotes.Function(name: string): RemoteFunction
	return getOrCreate("RemoteFunction", name) :: RemoteFunction
end

function Remotes.Unreliable(name: string): UnreliableRemoteEvent
	return getOrCreate("UnreliableRemoteEvent", name) :: UnreliableRemoteEvent
end

return Remotes
