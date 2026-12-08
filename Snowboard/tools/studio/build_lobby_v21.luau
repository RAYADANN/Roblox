-- builder-lobby-v21 (11.11): повтор правок лобби v2.1 в Edit (execute_luau, по частям: PART 1..4 отдельными вызовами).
-- Исходное состояние = лобби v2 (снимок ServerStorage._Snapshots.lobby_v2_before → после v2; «до v2.1» = lobby_v21_before).
-- Place не сохраняется агентами: если Studio упал до сохранения Daniil — запустить этот файл по частям на лобби v2.

-- ═════ PART 1: доски витрин меньше, центр над диском, надписи ниже, заливка Highlight = 1 ═════
do
	local function vext(cf, s)
		return (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
	end
	local function proc(folder, scale, secretScale, discK, gap, signGap)
		for _, it in folder:GetChildren() do
			if it:IsA("Model") and it.Name:match("^Item_") then
				local b
				for _, c in it:GetChildren() do
					if c:IsA("Model") and c.Name:match("^Board_") then b = c end
				end
				local dc = it.DiscBase.Position
				b:ScaleTo(if it.Name == "Item_Seraph" then secretScale else scale)
				if discK ~= 1 then
					for _, n in { "DiscBase", "DiscRing", "DiscTop", "Pool" } do
						local p = it:FindFirstChild(n)
						if p then
							p.Size = Vector3.new(p.Size.X, p.Size.Y * discK, p.Size.Z * discK)
							p.Position = Vector3.new(dc.X, p.Position.Y, dc.Z)
						end
					end
				end
				local discTop = it.DiscTop.Position.Y + it.DiscTop.Size.X / 2
				local cf, s = b:GetBoundingBox()
				local h = vext(cf, s)
				local newC = Vector3.new(dc.X, discTop + gap + h, dc.Z)
				b:PivotTo(b:GetPivot() + (newC - cf.Position))
				b:SetAttribute("SpinCenter", newC)
				for _, d in b:GetDescendants() do
					if d:IsA("Highlight") then d.FillTransparency = 1 end
				end
				local sa = it:FindFirstChild("SignAnchor")
				if sa then sa.Position = Vector3.new(dc.X, newC.Y + h + signGap, dc.Z) end
				local pl = it.DiscTop:FindFirstChildWhichIsA("PointLight")
				if pl then pl.Range *= 0.8 end
			end
		end
	end
	proc(workspace.Lobby.PremiumBoards, 2.4, 2.8, 0.75, 2.2, 4.6)
	proc(workspace.Lobby.Showcase, 2.0, 2.0, 0.85, 1.8, 3.0)
	local sa = workspace.Lobby.Showcase.SignAnchor
	sa.Position = Vector3.new(sa.Position.X, 4880.9 + 22, sa.Position.Z)
end

-- ═════ PART 2: табло ближе к площади, забор/ёлки назад, снос старых лавок ═════
do
	local L = workspace.Lobby
	local function place(m, pos, target)
		local p = m:GetPivot()
		m:PivotTo(CFrame.lookAt(Vector3.new(pos.X, p.Y, pos.Z), Vector3.new(target.X, p.Y, target.Z)))
	end
	place(L.TopSpenders, Vector3.new(54, 0, 12150), Vector3.new(0, 0, 12172))
	place(L.MostPlayed, Vector3.new(-54, 0, 12152), Vector3.new(0, 0, 12172))
	L.Decor.Fence:PivotTo(L.Decor.Fence:GetPivot() + Vector3.new(0, 0, 40))
	for _, m in L.Decor.Pines:GetChildren() do
		local p = m:GetPivot().Position
		if p.Z > 12195 and math.abs(p.X) < 60 then m:PivotTo(m:GetPivot() + Vector3.new(0, 0, 32)) end
	end
	for _, n in { "Hut_LOCKER", "Hut_DAILY" } do L.Huts[n]:Destroy() end
	local bigcoin = L.Huts.Hut_SHOP.ShopDress.BigCoin
	bigcoin.Parent = L.Huts
	bigcoin.Name = "_BigCoinKeep"
	L.Huts.Hut_SHOP:Destroy()
	L.Zone_Shop:Destroy()
end

-- PART 3/4 (лавки: _G.__HutBuild / __HutDress / __HutGoods + запуск) — код в отчёте builder_lobby_v21.md не дублируется;
-- полный текст функций: docs/reports/builder_lobby_v21_huts.luau
