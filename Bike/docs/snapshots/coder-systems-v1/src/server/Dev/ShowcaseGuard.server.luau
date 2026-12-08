--!nonstrict
-- Dev/ShowcaseGuard (owner: vfx) — Studio only. The old in-place Script workspace.VfxShowcase.Driver ran on the
-- SERVER in Play: its :Emit() calls are not replicated, so the showcase looked empty, and its Mount moves fought the
-- client. The client now drives the showcase (StarterPlayerScripts.Client.Dev.Showcase); this stops the server copy.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local function stop(d)
	if d and d:IsA("BaseScript") then
		d.Enabled = false
	end
end
local vs = workspace:FindFirstChild("VfxShowcase")
if vs then
	stop(vs:FindFirstChild("Driver"))
	vs.ChildAdded:Connect(function(c)
		if c.Name == "Driver" then
			stop(c)
		end
	end)
end
