--!strict
-- DevStrip (coder-perf, 06.11): in Play only, removes the developers' Edit-only scenery from the running copy of the
-- place (the saved place is untouched; Edit keeps everything). Found by perf_0611: workspace._VfxLibStage alone is
-- ~67k instances / 33k parts / 144 enabled emitters, ServerStorage._VfxLib ~40k (VFX packs and preview loops) —
-- the server simulated, streamed and kept them in memory every frame, and in Studio Play the server shares the
-- process with the client (server 19 → 25+ FPS without them). Nothing in game code uses them.
-- Keep them in Play (e.g. a vfx agent testing on its stage): workspace attribute KeepDevStages = true.
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsRunning() or workspace:GetAttribute("KeepDevStages") == true then
	return
end

local function isDev(c: Instance): boolean
	local n = c.Name
	return n == "_VfxLibStage" or n == "_VfxPreviewRuntime" or string.sub(n, 1, 10) == "_VfxStage_"
end

local removed = 0
for _, c in workspace:GetChildren() do
	if isDev(c) then
		removed += #c:GetDescendants() + 1
		c:Destroy()
	end
end
local lib = ServerStorage:FindFirstChild("_VfxLib")
if lib then
	removed += #lib:GetDescendants() + 1
	lib:Destroy()
end
if removed > 0 then
	print(("[DevStrip] removed %d dev-only instances from the Play copy (KeepDevStages=true keeps them)"):format(removed))
end
