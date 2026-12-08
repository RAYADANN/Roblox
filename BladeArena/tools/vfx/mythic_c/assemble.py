# склейка build_showcase.luau из MythicCFx.luau + PreviewDriver.luau + skeleton_full.luau (запуск из этой папки)
m=open("MythicCFx.luau",encoding="utf-8").read(); drv=open("PreviewDriver.luau",encoding="utf-8").read(); sk=open("skeleton_full.luau",encoding="utf-8").read()
head = ("-- vfx-mythicC: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicC_v1 одним вызовом (Studio → execute_luau или Command Bar).\n"
"-- Модуль MythicCFx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py). Place не сохранять.\n"
"-- Запуск эффектов: _G.MCDriver = require(workspace.VFX_Showcase.MythicC_v1.PreviewDriver:Clone()); _G.MCDriver.start(workspace.VFX_Showcase.MythicC_v1)\n")
open("build_showcase.luau","w",encoding="utf-8").write(head+"local MODULE_SRC = [=====["+m+"]=====]\nlocal DRIVER_SRC = [=====["+drv+"]=====]\n"+sk)
