# склейка build_showcase.luau из MythicB2Fx.luau + PreviewDriver.luau + skeleton.luau (запуск из этой папки)
m=open("MythicB2Fx.luau",encoding="utf-8").read(); drv=open("PreviewDriver.luau",encoding="utf-8").read(); sk=open("skeleton.luau",encoding="utf-8").read()
head="""-- vfx-mythicB2: ПЕРЕСБОРКА витрины Workspace.VFX_Showcase.MythicB_v2 одним вызовом (Studio → execute_luau или Command Bar).
-- Модуль MythicB2Fx и PreviewDriver встроены строками (исходники рядом; склейка assemble.py).
-- Запуск эффектов: _G.MB2Driver = require(workspace.VFX_Showcase.MythicB_v2.PreviewDriver:Clone()); _G.MB2Driver.start(workspace.VFX_Showcase.MythicB_v2)
"""
open("build_showcase.luau","w",encoding="utf-8").write(head+"local MODULE_SRC = [=====["+m+"]=====]\nlocal DRIVER_SRC = [=====["+drv+"]=====]\n"+sk)
