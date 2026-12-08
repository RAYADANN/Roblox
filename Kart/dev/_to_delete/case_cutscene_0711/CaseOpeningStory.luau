--!nonstrict
-- CaseOpeningStory (vfx 07.11): shared body of the CaseOpening_A / CaseOpening_B stories. Buttons at the top play
-- the cut-scene (client module StarterPlayerScripts.Client.ui.CaseOpening) on mock drops: x1 Common, x1 Mythic, x10.
-- Mounting plays "x1 Common" once. Variant B moves the Studio camera to the sky stage and puts it back afterwards.
local mount = require(script.Parent.mount)

local SAMPLES = {
	{ "x1 Common", { caseId = "SkillCase", items = { { kind = "Skill", id = "Shotgun", rarity = "Common", isNew = true, refund = 0 } } } },
	{ "x1 Legendary", { caseId = "BucksCarCase", items = { { kind = "Kart", id = "UFOHover", rarity = "Legendary", isNew = true, refund = 0 } } } },
	{ "x1 Mythic", { caseId = "DemonicCase", items = { { kind = "Kart", id = "OfficeChairRacer", rarity = "Mythic", isNew = true, refund = 0 } } } },
	{ "x1 Dupe", { caseId = "KillFxCase", items = { { kind = "KillFx", id = "IceShatter", rarity = "Rare", isNew = false, refund = 120 } } } },
	{ "x10", { caseId = "SkillCase", items = {
		{ kind = "Skill", id = "Shotgun", rarity = "Common", isNew = false, refund = 40 },
		{ kind = "Skill", id = "LaserRifle", rarity = "Rare", isNew = true, refund = 0 },
		{ kind = "Skill", id = "Shotgun", rarity = "Common", isNew = false, refund = 40 },
		{ kind = "Skill", id = "SkyHammer", rarity = "Epic", isNew = true, refund = 0 },
		{ kind = "Skill", id = "Shotgun", rarity = "Common", isNew = false, refund = 40 },
		{ kind = "Skill", id = "LaserRifle", rarity = "Rare", isNew = false, refund = 80 },
		{ kind = "Skill", id = "SpiritWave", rarity = "Legendary", isNew = true, refund = 0 },
		{ kind = "Skill", id = "Shotgun", rarity = "Common", isNew = false, refund = 40 },
		{ kind = "Skill", id = "LaserRifle", rarity = "Rare", isNew = false, refund = 80 },
		{ kind = "Skill", id = "Shotgun", rarity = "Common", isNew = false, refund = 40 },
	} } },
}

return function(variant: string)
	return function(target: Instance)
		local CaseOpening = require(mount.client():WaitForChild("ui"):WaitForChild("CaseOpening"))
		local stop
		local bar = Instance.new("Frame")
		bar.Name = "StoryButtons"
		bar.BackgroundTransparency = 1
		bar.Size = UDim2.new(1, 0, 0, 34)
		bar.ZIndex = 2000
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.Padding = UDim.new(0, 6)
		list.Parent = bar
		local function play(sample)
			if stop then
				stop:cancel()
			end
			stop = CaseOpening.Play(sample, function() end, { variant = variant, parent = target })
		end
		for _, s in SAMPLES do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0, 96, 1, 0)
			b.Text = s[1]
			b.ZIndex = 2000
			b.Activated:Connect(function()
				play(s[2])
			end)
			b.Parent = bar
		end
		bar.Parent = target
		play(SAMPLES[1][2])
		return function()
			if stop then
				stop:cancel()
			end
			bar:Destroy()
		end
	end
end
