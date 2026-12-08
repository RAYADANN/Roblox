--!nonstrict
-- BotFace (ui-hud2 07.11): bots' head-shots. The server (BotService/Persona) puts a stripped avatar (head + upper
-- torso + hair / hat / glasses + clothes) per bot persona in ReplicatedStorage.BotFaces.<id> and the id in the kart
-- attribute BotFace. Here: the model is prepared ONCE per id (anchored, camera framing computed) and cached; every
-- portrait gets its own clone (an instance has one parent) in a ViewportFrame — static, so it renders like an image.
-- API: BotFace.get(id, cb(entry | nil)) — entry = { model = template, cam = CFrame }; cb may run later (model replicates
-- a moment after the attribute) or never (no model in 10 s → cb(nil)).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotFace = {}
local cache: { [string]: any } = {}
local waiting: { [string]: { (any) -> () } } = {}

local FOV = 32

local function prepare(src: Model)
	local m = src:Clone()
	local head = m:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return nil
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	-- head-shot framing: in front of the face, a bit above the eyes, slightly looking down (like AvatarHeadShot)
	local cf = head.CFrame
	local h = head.Size.Y
	local target = cf.Position + cf.UpVector * (h * 0.05)
	local dist = (h * 1.12) / math.tan(math.rad(FOV / 2))
	local eye = target + cf.LookVector * dist + cf.UpVector * (dist * 0.12) + cf.RightVector * (dist * -0.06)
	return { model = m, cam = CFrame.lookAt(eye, target), fov = FOV }
end

function BotFace.get(id: string, cb: (any) -> ())
	if cache[id] ~= nil then
		cb(cache[id] or nil)
		return
	end
	local list = waiting[id]
	if list then
		table.insert(list, cb)
		return
	end
	waiting[id] = { cb }
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("BotFaces", 10)
		local src = folder and folder:WaitForChild(id, 10)
		local entry = src and src:IsA("Model") and prepare(src) or nil
		cache[id] = entry or false
		local cbs = waiting[id]
		waiting[id] = nil
		for _, f in cbs do
			task.spawn(f, entry)
		end
	end)
end

return BotFace
