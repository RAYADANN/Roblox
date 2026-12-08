# склейка build_showcase.luau из FrostBooFx.luau + PreviewDriver.luau + skeleton.luau (запуск из этой папки)
m=open("FrostBooFx.luau",encoding="utf-8").read(); drv=open("PreviewDriver.luau",encoding="utf-8").read(); sk=open("skeleton.luau",encoding="utf-8").read()
head=open("build_showcase.luau",encoding="utf-8").read().split("local MODULE_SRC")[0]
open("build_showcase.luau","w",encoding="utf-8").write(head+"local MODULE_SRC = [=====["+m+"]=====]\nlocal DRIVER_SRC = [=====["+drv+"]=====]\n"+sk)
