--!nocheck
-- tools/build_park_steps.luau — порядок пересборки Zone1 v2 (SSX-парк) + лобби на вершине. level-designer v2, 10.11.
-- Каждый шаг — отдельный execute_luau (Edit). Снимок «до»: ServerStorage._Snapshots.level-v2_before (теги в атрибуте _Tags).
-- 0) (только с нуля) удалить workspace.Mountain.Zone1, Mountain.Forest/Outcrops/FinishArea, Massif.Flanks/Summit/Cliffs/TrackProxy.
-- 1) вставить tools/build_park_lib.luau   → _LevelTools.Zone1Build (+ переустановка _BuilderTools.World/Dress)
-- 2) local S=require(game.ServerStorage._LevelTools.Zone1Build)
--    for _,r in {{-300,1500},{1500,4000},{4000,7000},{7000,9500},{9500,11960}} do S.surface(r[1],r[2]) end
--    S.body(-300,6000); S.body(6000,11960); S.cliff()
-- 3) tools/seam_check_park.luau → ожидаемо steps≈44 (≤0.44, края 300-широкой плиты в повороте s≈200–300), miss≈2
-- 4) вставить tools/build_park_props.luau → _LevelTools.ParkProps;
--    local P=require(...ParkProps); P.build(1,20); P.build(21,60); P.chute(); P.markers()
-- 5) лобби (код — в этом файле ниже, функция moveLobby): Lobby:PivotTo на вершину (s=-136, открытый край вниз),
--    Lift1 (старый StartPad) удалён, LobbyReturn, EdgeFence, DropInArch.
-- 6) вставить tools/build_park_world.luau → _LevelTools.ParkWorld; G.flanks(-300,4000); G.flanks(4000,8000); G.flanks(8000,11960);
--    G.back(); G.finish(); G.peaks(); G.proxy(); G.forest(-300,4000,17); G.forest(4000,8000,34); G.forest(8000,11960,51);
--    G.outcrops(71,110,false); G.outcrops(72,45,true); затем удалить ёлки/скалы, пересекающие Surface/Elements.
local function moveLobby()
	local L = require(game.ServerStorage._LevelTools.Zone1Build).L
	local W = require(game.ServerStorage._BuilderTools.World)
	local lob = workspace.Lobby
	local c = L.P(-136)
	local d = L.D(-136); local dh = Vector3.new(d.X, 0, d.Z).Unit
	local base = c + Vector3.new(0, -0.7, 0)
	lob:PivotTo(CFrame.lookAt(base, base - dh) * CFrame.new(0, 0, 4):Inverse() * lob:GetPivot()) -- старый центр плазы (0,0,4)
	local p = L.at(-45, 0) + Vector3.new(0, 3.3, 0)
	local lr = L.marker(Vector3.new(6, 6, 6), CFrame.lookAt(p, p + dh), lob, "LobbyReturn", { "LobbyReturn" }); lr:SetAttribute("Zone", 1)
	local fen = Instance.new("Model"); fen.Name = "EdgeFence"; fen.Parent = lob
	for side = -1, 1, 2 do for k = 0, 2 do local q = L.at(-22 + k * 8.4 + 4.2, side * 124); W.fence(fen, CFrame.lookAt(q, q + dh) * CFrame.Angles(0, math.pi / 2, 0), 1) end end
	local arch = W.arch(workspace.Mountain.Zone1, L.upright(44, 0), 2.4, false, "BUNNY SLOPE", 2 * L.half(44) + 2 * L.BW + 6); arch.Name = "DropInArch"
	for _, x in arch:GetDescendants() do if x:IsA("BasePart") then x.CanCollide = false; x.CanQuery = false end end
end
return moveLobby
