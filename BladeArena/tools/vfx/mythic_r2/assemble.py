# vfx-mythicR2: склейка MythicR2Fx.luau (engine + zones + common + vars(R v1) + vars2) и build_showcase.luau. Запуск: python3 assemble.py (из этой папки)
import os
D = os.path.dirname(os.path.abspath(__file__))
rd = lambda n: open(os.path.join(D, n), encoding="utf-8").read()
zones = "local Z = {}\n" + rd("zones.luau") + "M.ZONES = Z\n"
vars1 = rd("vars.luau")
cut = vars1.index("M.VARIANTS = VARS")
mod = (rd("engine.luau").replace("--@@ZONES@@", zones) + "\n" + rd("common.luau") + "\n" + vars1[:cut] + "\n" + rd("vars2.luau") + "\n" + vars1[cut:])
mod = mod.replace("-- MythicRFx v1 (vfx-mythicR, 26.11.2026)", "-- MythicR2Fx v2 (vfx-mythicR2, 26.11.2026; база MythicRFx v1)", 1)
open(os.path.join(D, "MythicR2Fx.luau"), "w", encoding="utf-8").write(mod)
hd = ("-- vfx-mythicR2: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_R_v2 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.\n"
      "-- Запуск эффектов: _G.MR2Driver = require(workspace.VFX_Showcase.Mythic_R_v2.PreviewDriver:Clone()); _G.MR2Driver.start(workspace.VFX_Showcase.Mythic_R_v2)\n")
open(os.path.join(D, "build_showcase.luau"), "w", encoding="utf-8").write(
    hd + "local MODULE_SRC = [=====[" + mod + "]=====]\nlocal DRIVER_SRC = [=====[" + rd("PreviewDriver.luau") + "]=====]\n" + rd("skeleton.luau"))
print(len(mod.split("\n")), "lines", len(mod), "bytes")
