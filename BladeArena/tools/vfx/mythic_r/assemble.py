# vfx-mythicR: склейка MythicRFx.luau (engine + zones + common + vars) и build_showcase.luau. Запуск: python3 assemble.py (из этой папки)
import os
D = os.path.dirname(os.path.abspath(__file__))
rd = lambda n: open(os.path.join(D, n), encoding="utf-8").read()
zones = "local Z = {}\n" + rd("zones.luau") + "M.ZONES = Z\n"
mod = rd("engine.luau").replace("--@@ZONES@@", zones) + "\n" + rd("common.luau") + "\n" + rd("vars.luau")
open(os.path.join(D, "MythicRFx.luau"), "w", encoding="utf-8").write(mod)
hd = ("-- vfx-mythicR: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_R_v1 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.\n"
      "-- Запуск эффектов: _G.MRDriver = require(workspace.VFX_Showcase.Mythic_R_v1.PreviewDriver:Clone()); _G.MRDriver.start(workspace.VFX_Showcase.Mythic_R_v1)\n")
open(os.path.join(D, "build_showcase.luau"), "w", encoding="utf-8").write(
    hd + "local MODULE_SRC = [=====[" + mod + "]=====]\nlocal DRIVER_SRC = [=====[" + rd("PreviewDriver.luau") + "]=====]\n" + rd("skeleton.luau"))
print(len(mod.split("\n")), "lines", len(mod), "bytes")
