# упаковка исходников в rbxmx (Folder MA3_Src: MythicA3Fx, PreviewDriver) для загрузки через Open Cloud
from xml.sax.saxutils import escape
def ms(name, src, ref):
    return f'<Item class="ModuleScript" referent="{ref}"><Properties><string name="Name">{name}</string><ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString></Properties></Item>'
m=open("MythicA3Fx.luau",encoding="utf-8").read(); d=open("PreviewDriver.luau",encoding="utf-8").read()
x=('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4"><Item class="Folder" referent="RBX0"><Properties><string name="Name">MA3_Src</string></Properties>'
   + ms("MythicA3Fx", m, "RBX1") + ms("PreviewDriver", d, "RBX2") + '</Item></roblox>')
open("ma3_src.rbxmx","w",encoding="utf-8").write(x)
