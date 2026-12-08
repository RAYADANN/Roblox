import sys
p = sys.argv[1]; sec = open(sys.argv[2], encoding="utf-8").read()
s = open(p, encoding="utf-8").read()
a = s.index("---------------------------------------------------------------- v7: ТЕМАТИЧЕСКИЕ")
b = s.index("---------------------------------------------------------------- API")
s = s[:a] + sec + "\n" + s[b:]
open(p, "w", encoding="utf-8").write(s)
print("ok", len(s))
