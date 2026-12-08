--!strict
-- TutorialFx (tutorial v2, 12.11): how a tutorial FREEZE feels outside the hint UI — the world dims and cools a little
-- (Lighting ColorCorrection) and every sound bus is muffled (EqualizerSoundEffect on Music / Sfx / SFX: highs and mids
-- cut = «under water», the low end stays). In 0.2 s, out 0.25 s. The vignette is drawn by hud/TutorialHint.
-- Presentation only: listens to Tutorial.FrozenChanged.
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local TutorialFx = {}

TutorialFx.CONFIG = {
	InTime = 0.2,
	OutTime = 0.25,
	Saturation = -0.35,
	Contrast = 0.06,
	Brightness = -0.04,
	Tint = Color3.fromRGB(226, 236, 255),
	HighGain = -26, -- dB
	MidGain = -12,
	LowGain = 0,
	Buses = { "Music", "Sfx", "SFX" },
}

local cc: ColorCorrectionEffect? = nil
local eqs: { EqualizerSoundEffect } = {}

local function colorCorrection(): ColorCorrectionEffect
	if cc and cc.Parent then
		return cc
	end
	local c = Instance.new("ColorCorrectionEffect")
	c.Name = "TutorialFreeze"
	c.Enabled = false
	c.Parent = Lighting
	cc = c
	return c
end

local function equalizers(): { EqualizerSoundEffect }
	for i = #eqs, 1, -1 do
		if not eqs[i].Parent then
			table.remove(eqs, i)
		end
	end
	for _, name in TutorialFx.CONFIG.Buses do
		local bus = SoundService:FindFirstChild(name)
		if bus and bus:IsA("SoundGroup") and not bus:FindFirstChild("TutorialMuffle") then
			local q = Instance.new("EqualizerSoundEffect")
			q.Name = "TutorialMuffle"
			q.HighGain, q.MidGain, q.LowGain = 0, 0, 0
			q.Priority = 10
			q.Enabled = false
			q.Parent = bus
			table.insert(eqs, q)
		end
	end
	return eqs
end

local function set(on: boolean)
	local C = TutorialFx.CONFIG
	local info = TweenInfo.new(if on then C.InTime else C.OutTime, Enum.EasingStyle.Quad,
		if on then Enum.EasingDirection.Out else Enum.EasingDirection.In)
	local c = colorCorrection()
	c.Enabled = true
	TweenService:Create(c, info, {
		Saturation = if on then C.Saturation else 0,
		Contrast = if on then C.Contrast else 0,
		Brightness = if on then C.Brightness else 0,
		TintColor = if on then C.Tint else Color3.new(1, 1, 1),
	}):Play()
	for _, q in equalizers() do
		q.Enabled = true
		TweenService:Create(q, info, {
			HighGain = if on then C.HighGain else 0,
			MidGain = if on then C.MidGain else 0,
			LowGain = if on then C.LowGain else 0,
		}):Play()
	end
end

function TutorialFx.Start(tutorial: any)
	tutorial.FrozenChanged:Connect(function(on: boolean)
		local ok, err = pcall(set, on)
		if not ok then
			warn("[TutorialFx]", err)
		end
	end)
end

return TutorialFx
