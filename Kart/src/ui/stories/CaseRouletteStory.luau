--!nonstrict
-- CaseRouletteStory (vfx 07.11): shared body of the CaseRoulette_* stories. Plays the case roulette (client module
-- StarterPlayerScripts.Client.ui.CaseOpening) on a mock CaseResult; a "REPLAY" button plays it again.
local mount = require(script.Parent.mount)

local SAMPLES = {
	x1Common = { caseId = "SkillCase", items = { { kind = "Skill", id = "Shotgun", rarity = "Common", isNew = true, refund = 0 } } },
	x1Mythic = { caseId = "DemonicCase", items = { { kind = "Kart", id = "OfficeChairRacer", rarity = "Mythic", isNew = true, refund = 0 } } },
	x3 = { caseId = "KillFxCase", items = {
		{ kind = "KillFx", id = "ConfettiPop", rarity = "Common", isNew = false, refund = 180 },
		{ kind = "KillFx", id = "GhostRise", rarity = "Epic", isNew = true, refund = 0 },
		{ kind = "KillFx", id = "IceShatter", rarity = "Rare", isNew = true, refund = 0 },
	} },
	x10 = { caseId = "DemonicCase", items = {
		{ kind = "Kart", id = "OldTaxi", rarity = "Rare", isNew = false, refund = 300 },
		{ kind = "Kart", id = "PoliceCruiser", rarity = "Rare", isNew = true, refund = 0 },
		{ kind = "Kart", id = "OldTaxi", rarity = "Rare", isNew = false, refund = 300 },
		{ kind = "Kart", id = "MiniTank", rarity = "Epic", isNew = true, refund = 0 },
		{ kind = "Kart", id = "OldTaxi", rarity = "Rare", isNew = false, refund = 300 },
		{ kind = "Kart", id = "PoliceCruiser", rarity = "Rare", isNew = false, refund = 300 },
		{ kind = "Kart", id = "UFOHover", rarity = "Legendary", isNew = true, refund = 0 },
		{ kind = "Kart", id = "OldTaxi", rarity = "Rare", isNew = false, refund = 300 },
		{ kind = "Kart", id = "MiniTank", rarity = "Epic", isNew = false, refund = 300 },
		{ kind = "Kart", id = "OldTaxi", rarity = "Rare", isNew = false, refund = 300 },
	} },
}

return function(which: string)
	return function(target: Instance)
		local CaseOpening = require(mount.client():WaitForChild("ui"):WaitForChild("CaseOpening"))
		local p
		local function play()
			if p then
				p:cancel()
			end
			p = CaseOpening.Play(SAMPLES[which], nil, { parent = target })
		end
		local b = Instance.new("TextButton")
		b.Name = "Replay"
		b.Text = "REPLAY"
		b.Size = UDim2.fromOffset(90, 28)
		b.ZIndex = 2000
		b.Activated:Connect(play)
		b.Parent = target
		play()
		return function()
			if p then
				p:cancel()
			end
			b:Destroy()
		end
	end
end
