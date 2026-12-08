--!strict
-- Vfx/Ambient (vfx v1): амбиент мира Forest — светлячки, пыльца в лучах, листопад (Loop.AmbientForest).
-- Держатель-бокс 110×36×110 едет за камерой (10 Гц), включён только пока я в мире Forest (своём или зрителем).
local Ambient = {}

local Fx: any = nil
local Run: any = nil
local nodes: { Instance } = {}
local box: BasePart? = nil
local on = false

local function want(): boolean
	if not Run then
		return false
	end
	-- витрина: атрибут workspace._VfxShowcase.Ambient = true включает лес и в лобби (показ Daniil)
	local sc = workspace:FindFirstChild("_VfxShowcase")
	if sc and sc:GetAttribute("Ambient") == true then
		return true
	end
	return Run.State ~= "Lobby" and Run.World == "Forest"
end

function Ambient.Step()
	if not Fx then
		return
	end
	local w = want()
	if w and #nodes == 0 then
		nodes = Fx.Lib.Loop("AmbientForest", workspace, nil)
		for _, n in nodes do
			if n:IsA("BasePart") then
				box = n
			end
		end
	end
	if w ~= on then
		on = w
		Fx.Lib.SetRate(nodes, if w then 1 else 0)
	end
	local cam = workspace.CurrentCamera
	if on and box and cam then
		local p = cam.CFrame.Position + cam.CFrame.LookVector * 20
		box.CFrame = CFrame.new(p.X, cam.CFrame.Position.Y + 4, p.Z)
	end
end

function Ambient.Start(fx: any, run: any)
	Fx, Run = fx, run
end

return Ambient
