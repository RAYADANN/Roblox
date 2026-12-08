--!nonstrict
-- Driver of workspace.VfxShowcase (Studio only; DevOnly). Burst effects (Mount attr Burst) emit every 2 s; trail movers (attr Mover) slide.
-- Works as Script inside VfxShowcase (Play) and pasted into execute_luau (Edit mode, scripts don't run there). New run replaces the old one (token).
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local root = workspace:FindFirstChild("VfxShowcase")
if not root then
	return
end
local token = tostring(os.clock()) .. "_" .. tostring(math.random(1, 1e9))
root:SetAttribute("_DriverToken", token)
local MAX_TICKS = 108000 -- 1 h at 30 Hz, then exit
local t0, nextBurst = os.clock(), 0
task.spawn(function()
	for _ = 1, MAX_TICKS do
		if not root.Parent or root:GetAttribute("_DriverToken") ~= token then
			return
		end
		local t = os.clock() - t0
		for _, unit in root:GetChildren() do
			local m = unit:FindFirstChild("Mount")
			if m and m:IsA("BasePart") then
				local base = m:GetAttribute("_Base")
				if m:GetAttribute("Circle") and base then -- vfx-cosmetics: board-mannequin circles (r = attr Circle)
					m.CFrame = base * CFrame.Angles(0, -t * 1.5, 0) * CFrame.new(m:GetAttribute("Circle"), 0, 0)
				elseif m:GetAttribute("Mover") and base then
					m.CFrame = base * CFrame.new(math.sin(t * 1.6) * 6, math.sin(t * 3.1) * 0.4, 0)
				end
				if m:GetAttribute("Burst") and t >= nextBurst then
					for _, e in m:GetDescendants() do
						if e:IsA("ParticleEmitter") then
							local n = e:GetAttribute("Emit") or 1
							local d = e:GetAttribute("Delay")
							if type(d) == "number" and d > 0 then
								task.delay(d, function()
									if e.Parent then
										e:Emit(n)
									end
								end)
							else
								e:Emit(n)
							end
						end
					end
				end
			end
		end
		if t >= nextBurst then
			nextBurst = t + 2
		end
		task.wait(1 / 30)
	end
end)
