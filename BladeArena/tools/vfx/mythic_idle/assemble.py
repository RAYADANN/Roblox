# склейка build_showcase.luau из MythicIdleFx.luau + PreviewDriver.luau + skeleton.luau (запуск из этой папки)
m=open("MythicIdleFx.luau",encoding="utf-8").read(); drv=open("PreviewDriver.luau",encoding="utf-8").read(); sk=open("skeleton.luau",encoding="utf-8").read()
head = ("-- vfx-idle: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.Mythic_Idle_v1 одним вызовом (Studio → execute_luau или Command Bar).\n"
"-- Модуль MythicIdleFx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py). Place не сохранять.\n"
"-- Запуск эффектов: _G.MIDriver = require(workspace.VFX_Showcase.Mythic_Idle_v1.PreviewDriver:Clone()); _G.MIDriver.start(workspace.VFX_Showcase.Mythic_Idle_v1)\n")
open("build_showcase.luau","w",encoding="utf-8").write(head+"local MODULE_SRC = [=====["+m+"]=====]\nlocal DRIVER_SRC = [=====["+drv+"]=====]\n"+sk)
