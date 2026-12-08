# Вставка раунда 2 в SugarRushMesh.luau (после строки local VARS = ...). Запуск: python3 patch_r2.py <module.luau> <round2.luau> <out>
import sys
src, r2, out = sys.argv[1:4]
s = open(src, encoding='utf-8').read(); add = open(r2, encoding='utf-8').read()
assert 'РАУНД 2' not in s, 'already patched'
key = "local VARS = { A = A, B = B, C = C, ['4b'] = F4b, ['4c'] = F4c, ['4d'] = F4d, ['4e'] = F4e, ['4f'] = F4f, ['4g'] = F4g }\n"
assert key in s
s = s.replace(key, key + add + "\n")
old = "\t\tif s.zones then zonesStep(st, s) end\n"
assert old in s
s = s.replace(old, "\t\tif s.zones then if s.fixed then s.fixed(st, s) else zonesStep(st, s) end end\n")
open(out, 'w', encoding='utf-8').write(s)
print('ok', len(s))
