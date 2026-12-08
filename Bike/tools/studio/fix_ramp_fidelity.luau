-- import-ramps-gear 14.11: CollisionFidelity у *_Col рамп v2. Прямое присваивание в Edit игнорируется,
-- нужен ApplyMesh из CreateMeshPartAsync. 14.11 падало "Failed to load mesh asset" (сеть ПК) — запустить повторно в командной строке Studio.
local AS = game:GetService("AssetService")
local FID = {RampS_Col="PreciseConvexDecomposition",RampM_Col="PreciseConvexDecomposition",RampL_Col="PreciseConvexDecomposition",Quarter_Col="PreciseConvexDecomposition",Step_ColKick="PreciseConvexDecomposition",Step_ColLand="Hull",Rail_Col="Box",NS_Straight_Col="Box",NS_TurnL_Col="PreciseConvexDecomposition",NS_TurnR_Col="PreciseConvexDecomposition",NS_Drop_Col="Box",NS_Support4_Col="Box",NS_Support7_Col="Box",NS_Support10_Col="Box",StartTower_ColDeck="Box",StartTower_ColRoll="PreciseConvexDecomposition",StartTower_ColRail="PreciseConvexDecomposition"}
for _, m in game.ReplicatedStorage.Assets.Ramps:GetChildren() do
	for _, p in m:GetChildren() do
		local f = p:IsA("MeshPart") and FID[p.Name]
		if f and p.CollisionFidelity.Name ~= f then
			local ok, err = pcall(function()
				local tmp = AS:CreateMeshPartAsync(p.MeshContent, { CollisionFidelity = Enum.CollisionFidelity[f] })
				p:ApplyMesh(tmp)
				tmp:Destroy()
			end)
			print(p.Name, ok and p.CollisionFidelity.Name or err)
			task.wait()
		end
	end
end
