"""Собирает BAVfxPreview.rbxmx (Script плагина + ModuleScript Core) из BAVfxPreview/*.luau.
Запуск: python tools/plugins/build_rbxmx.py  (из корня проекта или откуда угодно)."""
import os
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "BAVfxPreview")

def cdata(text):
    return "<![CDATA[" + text.replace("]]>", "]]]]><![CDATA[>") + "]]>"

def item(cls, ref, name, source, children="", extra=""):
    return (f'<Item class="{cls}" referent="{ref}"><Properties>'
            f'<string name="Name">{escape(name)}</string>{extra}'
            f'<ProtectedString name="Source">{cdata(source)}</ProtectedString>'
            f'</Properties>{children}</Item>')

def read(n):
    with open(os.path.join(SRC, n), encoding="utf-8") as f:
        return f.read()

core = item("ModuleScript", "RBX1", "Core", read("Core.luau"))
main = item("Script", "RBX0", "BAVfxPreview", read("BAVfxPreview.server.luau"), core,
            '<token name="RunContext">0</token><bool name="Disabled">false</bool>')
xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
       'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">' + main + '</roblox>')
out = os.path.join(HERE, "BAVfxPreview.rbxmx")
with open(out, "w", encoding="utf-8") as f:
    f.write(xml)
print("ok", out, len(xml))
