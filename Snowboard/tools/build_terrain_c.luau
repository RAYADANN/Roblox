--!nocheck
-- terrain-c: ПЕРЕСБОРКА варианта C «Пик» на Terrain. Запускать кусками через MCP execute_luau (Edit), по порядку:
--  0) python tools/level_v3/export_c.py  → tools/terrain_data/*.luau (Rojo → ServerStorage._TerrainData).
--     Копии билдеров: build_terrain_c_lib.luau → terrain_data/C_build.luau, build_terrain_c_parts.luau → terrain_data/C_parts.luau.
--  1) Снимок «до» (один раз): workspace.Mountain → ServerStorage._Snapshots["level-v3_before"], клон Lobby туда же, теги → атрибут _Tags.
--  2) STEP "terrain": workspace.Terrain:Clear(); затем повторять T.run(i, i+N, 20) с i = last+1, пока last < T.NRC*T.NCC-1 (≈4.2k чанков 32×32).
--  3) STEP "parts": build_parts() ниже (кикеры, рейлы, служебные теги, TrackNode, DropIn, Finish, лобби/финиш PivotTo, ёлки, камни, свет пещеры).
--  3b) ОБЯЗАТЕЛЬНО после "terrain": tools/fix_cave_portal_c.luau (level-v5b: открывает вход в ледяную пещеру по главной, ровняет пол порталов).
--  4) Проверки: tools/build_terrain_c_check.luau.
local TD = game.ServerStorage:WaitForChild("_TerrainData")
local T = require(TD.C_build)
local P = require(TD.C_parts)
local STEP = "terrain" -- "terrain" | "parts"
local START = 0 -- для "terrain": номер чанка, с которого продолжать
if STEP == "terrain" then
	if START == 0 then workspace.Terrain:Clear(); T.colors() end
	local last, vox, dt = T.run(START, START + 400, 20)
	return string.format("last chunk %d / %d, voxels %d, %.1f s", last, T.NRC * T.NCC - 1, vox, dt)
end
-- STEP "parts": см. tools/build_terrain_c_parts_run.luau (тот же код, что выполнялся через MCP)
return "see build_terrain_c_parts_run.luau"
