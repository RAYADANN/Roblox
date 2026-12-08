--!nonstrict
-- sync_case_models (vfx 07.11): run in Studio (Edit, command bar / execute_luau) after the 3d agent rebuilds
-- ServerStorage.CaseModels. Copies them to ReplicatedStorage.Assets.Cases (the client cut-scene CaseOpening.luau can
-- not read ServerStorage) and turns every static Fire (or a part with attribute LiveFire=true) into live fire from
-- the battle fire pack (Assets.Vfx.V5_FireVariants.DClassic.Burn.Top, recoloured red-orange for Demonic).
local RS = game:GetService("ReplicatedStorage")
local src = game:GetService("ServerStorage"):FindFirstChild("CaseModels")
assert(src, "ServerStorage.CaseModels is missing")
local A = RS:WaitForChild("Assets")
local top = A.Vfx.V5_FireVariants.DClassic.Burn.Top
local CS = ColorSequence.new
local old = A:FindFirstChild("Cases")
if old then
	old:Destroy()
end
local cases = src:Clone()
cases.Name = "Cases"

local function liveFire(p: BasePart, size: number)
	local k = size / 3.75
	local a = Instance.new("Attachment")
	a.Name = "LiveFire"
	a.Parent = p
	for _, e in top:GetChildren() do
		if e:IsA("ParticleEmitter") then
			local c = e:Clone()
			c.Enabled = true
			local kp = {}
			for _, q in c.Size.Keypoints do
				table.insert(kp, NumberSequenceKeypoint.new(q.Time, q.Value * k * 1.25, q.Envelope * k))
			end
			c.Size = NumberSequence.new(kp)
			if c.Name == "Body" then
				c.Color = CS({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 120)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 72, 24)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 10, 10)) })
			elseif c.Name == "Glow" then
				c.Color = CS(Color3.fromRGB(255, 90, 40), Color3.fromRGB(200, 20, 20))
			elseif c.Name == "Embers" then
				c.Color = CS(Color3.fromRGB(255, 170, 80), Color3.fromRGB(255, 40, 20))
			elseif c.Name == "Smoke" then
				c.Rate *= 0.5
			end
			c.Parent = a
		end
	end
end

local n = 0
for _, d in cases:GetDescendants() do
	if d:IsA("Fire") and d.Parent:IsA("BasePart") then
		liveFire(d.Parent, d.Size)
		d:Destroy()
		n += 1
	elseif d:IsA("BasePart") and d:GetAttribute("LiveFire") == true then
		liveFire(d, d:GetAttribute("FireSize") or 3)
		n += 1
	end
end
cases:SetAttribute("Note", "copy of ServerStorage.CaseModels for the client cut-scene (tools/sync_case_models.luau)")
cases.Parent = A
return ("Assets.Cases synced: %d models, %d live fires"):format(#cases:GetChildren(), n)
