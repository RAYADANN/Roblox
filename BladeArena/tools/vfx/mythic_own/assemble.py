# vfx-own: склейка MythicOwnFx.luau (engine.luau + зоны mythic_f1/zones_new.luau + vars.luau) и build_showcase.luau.
# Запуск: python assemble.py <папка mythic_own> <путь к zones_new.luau>
import sys, os
D = sys.argv[1] if len(sys.argv) > 1 else "."
ZP = sys.argv[2] if len(sys.argv) > 2 else os.path.join(D, "..", "mythic_f1", "zones_new.luau")
rd = lambda n: open(os.path.join(D, n), encoding="utf-8").read()
zones = "local Z = {}\n" + open(ZP, encoding="utf-8").read() + "M.ZONES = Z\n"
mod = rd("engine.luau").replace("--@@ZONES@@", zones) + "\n" + rd("vars.luau")
open(os.path.join(D, "MythicOwnFx.luau"), "w", encoding="utf-8").write(mod)
hd = ("-- vfx-own: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_Own_v1 одним вызовом (Studio → execute_luau или Command Bar). Place не сохранять.\n"
      "-- Эталоны V2/X2 берут модули со стендов MythicB_v1 / MythicC_v1 (если их нет — слоты эталонов без эффекта).\n"
      "-- Запуск эффектов: _G.MODriver = require(workspace.VFX_Showcase.Mythic_Own_v1.PreviewDriver:Clone()); _G.MODriver.start(workspace.VFX_Showcase.Mythic_Own_v1)\n")
open(os.path.join(D, "build_showcase.luau"), "w", encoding="utf-8").write(
    hd + "local MODULE_SRC = [=====[" + mod + "]=====]\nlocal DRIVER_SRC = [=====[" + rd("PreviewDriver.luau") + "]=====]\n" + rd("skeleton.luau"))
print(len(mod.split("\n")), "lines")
