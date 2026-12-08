--!nocheck
-- Замер «визуальной массы» ножей для CameraConfig.Viewmodel.KnifeVisual.Area (docs/reports/vm_knife_size.md).
-- Запуск: Studio, режим Edit, командная строка. Площадь силуэта ножа «плашмя» (вид поперёк плоскости клинка,
-- ось X кадра Grip→Tip), studs², в масштабе шаблона. Сетка лучей по временной копии в WorldModel
-- (ServerStorage._vmsize_tmp, удаляется сама). Результат — в Output строками для конфига. ~1 мин на все ножи.
local RS = game:GetService("ReplicatedStorage")
local STEP = 0.015

task.spawn(function()
	local wm = Instance.new("WorldModel")
	wm.Name = "_vmsize_tmp"
	wm.Parent = game:GetService("ServerStorage")
	local lines = {}
	local function measure(key, template)
		local m = template:Clone()
		local g = m:FindFirstChild("Grip", true)
		local t = m:FindFirstChild("Tip", true)
		if not (g and t) then
			m:Destroy()
			return
		end
		local frame = CFrame.lookAt(g.WorldPosition, t.WorldPosition)
		m:PivotTo(CFrame.new(0, 1000, 0) * frame:ToObjectSpace(m:GetPivot()))
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanQuery = p.Transparency < 0.9
			end
		end
		m.Parent = wm
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { m }
		local hits = 0
		for z = -1.15, 0.75, STEP do
			for y = -0.35, 0.35, STEP do
				if wm:Raycast(Vector3.new(-2, 1000 + y, z), Vector3.new(4, 0, 0), params) then
					hits += 1
				end
			end
		end
		table.insert(lines, string.format('["%s"] = %.3f,', key, hits * STEP * STEP))
		m:Destroy()
		task.wait()
	end
	for _, k in RS.Assets.Knives:GetChildren() do
		if k:IsA("Model") then
			measure(k.Name, k)
		end
	end
	for _, folder in RS.Assets.KnifeSkins:GetChildren() do
		for _, k in folder:GetChildren() do
			if k:IsA("Model") then
				measure(folder.Name .. "@" .. k.Name, k)
			end
		end
	end
	wm:Destroy()
	print("[KnifeVisual] Area:\n" .. table.concat(lines, "\n"))
end)
