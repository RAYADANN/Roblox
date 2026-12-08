# склейка build_showcase.luau из MythicA3Fx.luau + PreviewDriver.luau + skeleton.luau (запуск из этой папки)
m=open("MythicA3Fx.luau",encoding="utf-8").read(); drv=open("PreviewDriver.luau",encoding="utf-8").read(); sk=open("skeleton.luau",encoding="utf-8").read()
head = ("-- vfx-mythicA3: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicA_v3 одним вызовом (Studio → execute_luau или Command Bar).\n"
"-- Модуль MythicA3Fx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py). Place не сохранять.\n"
"-- Запуск эффектов: _G.MA3Driver = require(workspace.VFX_Showcase.MythicA_v3.PreviewDriver:Clone()); _G.MA3Driver.start(workspace.VFX_Showcase.MythicA_v3)\n")
open("build_showcase.luau","w",encoding="utf-8").write(head+"local MODULE_SRC = [=====["+m+"]=====]\nlocal DRIVER_SRC = [=====["+drv+"]=====]\n"+sk)
