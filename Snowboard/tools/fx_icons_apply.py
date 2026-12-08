#!/usr/bin/env python3
"""fx-icons 12.11: вписывает Icon = "rbxassetid://N" в конфиги по таблице docs/reports/fx_icons.md
(строки вида `| <Id> | <assetId> |`). Предметы — CosmeticConfig.List, кейсы Gear/Style — CosmeticConfig.Cases,
Secret — CaseConfig.Secret. Повторный запуск заменяет старый Icon. Запуск из корня проекта."""
import re, sys
ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
rep = open(f"{ROOT}/docs/reports/fx_icons.md", encoding="utf-8").read()
ids = dict(re.findall(r"^\|\s*(\w+)\s*\|\s*(\d{6,})\s*\|", rep, re.M))
assert len(ids) == 17, f"ожидалось 15 id, найдено {len(ids)}: {sorted(ids)}"
CASES = {"CaseGear": "Gear", "CaseStyle": "Style", "CaseSecret": "Secret"}

def put_item(text, key, aid):
    # строка каталога `{ Id = "X", ...` → после Id
    pat = re.compile(r'(\{ Id = "%s",)( Icon = "rbxassetid://\d+",)?' % re.escape(key))
    n = len(pat.findall(text)); assert n == 1, (key, n)
    return pat.sub(lambda m: m.group(1) + f' Icon = "rbxassetid://{aid}",', text)

def put_case(text, cid, aid):
    pat = re.compile(r'(\n(\t+)Id = "%s",\n)(\t+Icon = "rbxassetid://\d+",\n)?' % re.escape(cid))
    n = len(pat.findall(text)); assert n == 1, (cid, n)
    return pat.sub(lambda m: m.group(1) + f'{m.group(2)}Icon = "rbxassetid://{aid}",\n', text)

cos = f"{ROOT}/src/shared/CosmeticConfig.luau"; cas = f"{ROOT}/src/shared/CaseConfig.luau"
c = open(cos, encoding="utf-8").read(); k = open(cas, encoding="utf-8").read()
for key, aid in ids.items():
    if key in CASES:
        if CASES[key] == "Secret":
            k = put_case(k, "Secret", aid)
        else:
            c = put_case(c, CASES[key], aid)
    else:
        c = put_item(c, key, aid)
open(cos, "w", encoding="utf-8").write(c); open(cas, "w", encoding="utf-8").write(k)
print("ok", len(ids))
