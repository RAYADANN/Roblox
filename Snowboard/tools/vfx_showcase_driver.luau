--!nonstrict
-- visual-fix (11.11): the showcase driver now lives in src/client/Dev/ShowcaseDriver.luau (Rojo → StarterPlayerScripts.Client.Dev).
--   Play: runs by itself on the client (Dev/Showcase.client.luau, Studio only); F7 = teleport to the showcase / back.
--   Edit: paste this file into execute_luau / Command Bar (scripts don't run in Edit; lives 8 h; rerun replaces).
-- This text is also the Source of the in-place Script workspace.VfxShowcase.Driver: in Play it does nothing
-- (Server/Dev/ShowcaseGuard disables it anyway — server :Emit() is not replicated, that is why the showcase was empty).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() or RunService:IsRunning() then
	return
end
local m = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Dev.ShowcaseDriver:Clone()
return require(m).Run()
