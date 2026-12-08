# склейка build_showcase.luau = TITLES + skeleton.luau + MythicAFx.luau + PreviewDriver.luau (запуск из этой папки)
m=open("MythicAFx.luau",encoding="utf-8").read(); drv=open("PreviewDriver.luau",encoding="utf-8").read(); sk=open("skeleton.luau",encoding="utf-8").read()
tail='''local mod = Instance.new("ModuleScript"); mod.Name = "MythicAFx"; mod.Source = MODULE_SRC; mod.Parent = show
local drv = Instance.new("ModuleScript"); drv.Name = "PreviewDriver"; drv.Source = DRIVER_SRC; drv.Parent = show
local run = Instance.new("Script"); run.Name = "MARun"; run.RunContext = Enum.RunContext.Client
run.Source = "-- Play (только Studio): витрина MythicA_v1 крутится и в Play. В игре не используется.\\nif not game:GetService('RunService'):IsStudio() then return end\\nlocal show = script.Parent\\nshow:WaitForChild('MythicAFx'); task.wait(2)\\nrequire(show.PreviewDriver).start(show)\\n"
run.Parent = show
show.Parent = SC
_G.MADriver = require(show.PreviewDriver:Clone()); _G.MADriver.start(show) -- в Edit сразу крутим (повторный запуск скрипта сам остановит прошлый)
return "ok"
'''
pre='''local MODULE_SRC = [=====['''+m+''']=====]
local DRIVER_SRC = [=====['''+drv+''']=====]
if _G.MADriver then pcall(_G.MADriver.stop) end
'''
open("build_showcase.luau","w",encoding="utf-8").write(pre+sk+"\n"+tail)
