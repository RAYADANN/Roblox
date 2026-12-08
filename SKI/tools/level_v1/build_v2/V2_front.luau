--!nocheck
-- level-V2-build (lead): стена гор ВПЕРЕДИ за краем сетки V2 (Z < −14698). Запускать в Edit после V2_build (execute_luau, тело ниже). Катаемая зона не трогается.
return function()
	local T = workspace.Terrain
	local RP = RaycastParams.new(); RP.FilterType = Enum.RaycastFilterType.Include; RP.FilterDescendantsInstances = { T }
	local function g(x, z) local r = workspace:Raycast(Vector3.new(x, 8200, z), Vector3.new(0, -8400, 0), RP); return r and r.Position.Y end
	local fin, rng = 115, Random.new(77)
	for x = 2464, 5535, 128 do
		local e = (g(x + 64, -14690) or 600)
		T:FillBlock(CFrame.new(x + 64, (e - 200) / 2 - 100, -15100), Vector3.new(128, e + 200 - 8, 800), Enum.Material.Rock)
		T:FillBlock(CFrame.new(x + 64, e - 12, -15100), Vector3.new(128, 16, 800), Enum.Material.Snow)
	end
	for i = 0, 13 do
		local x = 2500 + i * 230 + rng:NextNumber(-60, 60)
		local top = fin + rng:NextNumber(900, 1450) + ((math.abs(x - 4000) > 900) and 250 or 0)
		local r = rng:NextNumber(300, 460)
		local z = -15050 - rng:NextNumber(0, 250)
		T:FillBall(Vector3.new(x, top - r, z), r, Enum.Material.Rock)
		T:FillBall(Vector3.new(x + rng:NextNumber(-40, 40), top - r * 0.55 + 20, z + r * 0.25), r * 0.5, Enum.Material.Snow)
		if i % 4 == 0 then task.wait() end
	end
end
