--!strict
-- Нож, торчащий в убитом (§3.2). Создаётся на сервере и приваривается к части тела —
-- реплицируется всем и летит вместе с рэгдоллом; удаляется вместе с моделью.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)

local BodyKnives = {}

local FOLDER_NAME = "StuckKnives"

local function folderFor(model: Model): Folder
	local existing = model:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = FOLDER_NAME
	f.Parent = model
	return f
end

function BodyKnives.attach(victim: Model, part: BasePart, hitPosition: Vector3, direction: Vector3, knifeId: string, skin: any?)
	local folder = folderFor(victim)
	if #folder:GetChildren() >= CombatConfig.MaxBodyKnives then
		return
	end
	local skinId = if type(skin) == "string" then skin else "" -- модельный скин бросившего (атрибут KnifeSkin)
	local info = KnifeModel.info(knifeId, skinId)
	local knife = KnifeModel.clone(knifeId, skinId)
	local tipPos = hitPosition + direction * CombatConfig.StickDepth
	knife:PivotTo(KnifeModel.pivotForTip(info, tipPos, direction, 0))

	local anchorPart = knife.PrimaryPart or knife:FindFirstChildWhichIsA("BasePart", true)
	for _, d in knife:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			if d ~= anchorPart and anchorPart then
				local inner = Instance.new("WeldConstraint")
				inner.Part0 = anchorPart
				inner.Part1 = d
				inner.Parent = d
			end
		end
	end
	if anchorPart then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = part
		weld.Part1 = anchorPart
		weld.Parent = anchorPart
	end
	knife.Parent = folder
end

return BodyKnives
