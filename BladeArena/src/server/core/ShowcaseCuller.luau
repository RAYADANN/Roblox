--!strict
-- perf-v3 (28.11): стенды агентов (VFX_Showcase, Bots_Showcase_v*, любые *_Showcase*) лежат в Workspace place для
-- просмотра в Edit. В игре они не нужны, но реплицируются всем: ~12 тыс. инстансов, ~260 включённых эмиттеров,
-- 4 Highlight (общий лимит движка 31) и 17 клиентских скриптов-рантаймов. На старте сервера (до входа игроков)
-- переносим их в ServerStorage._ShowcasesRuntime — Edit-place не меняется, после Stop всё на месте.
-- Studio: workspace-атрибут BA_KeepShowcases = true (поставить в Edit до Play) — стенды остаются в Play.
-- Studio: атрибут BA_KeepInPlay = true на самом стенде — остаётся только он (sound-v2, Sound_Showcase).

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local ShowcaseCuller = {}

local function isShowcase(inst: Instance): boolean
	return string.find(inst.Name, "Showcase", 1, true) ~= nil
end

function ShowcaseCuller.run(): number
	if RunService:IsStudio() and workspace:GetAttribute("BA_KeepShowcases") == true then
		return 0
	end
	local box = ServerStorage:FindFirstChild("_ShowcasesRuntime")
	if not box then
		box = Instance.new("Folder")
		box.Name = "_ShowcasesRuntime"
		box.Parent = ServerStorage
	end
	local moved = 0
	for _, child in workspace:GetChildren() do
		-- sound-v2: лёгкий стенд с атрибутом BA_KeepInPlay=true остаётся в Play (только Studio) — Sound_Showcase
		local keep = RunService:IsStudio() and child:GetAttribute("BA_KeepInPlay") == true
		if isShowcase(child) and not keep and not child:IsA("Terrain") and not child:IsA("Camera") then
			child.Parent = box
			moved += 1
		end
	end
	return moved
end

return ShowcaseCuller
