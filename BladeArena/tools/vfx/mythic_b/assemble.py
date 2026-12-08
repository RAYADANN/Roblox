# склейка build_showcase.luau из MythicBFx.luau + PreviewDriver.luau + skeleton.luau (запуск из этой папки)
m=open("MythicBFx.luau",encoding="utf-8").read(); drv=open("PreviewDriver.luau",encoding="utf-8").read(); sk=open("skeleton.luau",encoding="utf-8").read()
head="""-- vfx-mythicB: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicB_v1 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль MythicBFx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py).
-- Запуск эффекта: _G.MBDriver = require(workspace.VFX_Showcase.MythicB_v1.PreviewDriver:Clone()); _G.MBDriver.start(workspace.VFX_Showcase.MythicB_v1)
"""
open("build_showcase.luau","w",encoding="utf-8").write(head+"local MODULE_SRC = [=====["+m+"]=====]\nlocal DRIVER_SRC = [=====["+drv+"]=====]\n"+sk)
