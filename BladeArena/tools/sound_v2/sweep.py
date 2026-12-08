import sys
from search2 import search
cats=set(sys.argv[2].split(","))
seen={}
for q in sys.argv[3:]:
    try:
        for r in search(q,2,float(sys.argv[1])):
            if (r[3] in cats or "all" in cats) and r[0] not in seen: seen[r[0]]=r
    except Exception as e: print("ERR",q,e)
for r in sorted(seen.values(),key=lambda r:r[4]): print(f"{r[0]} {r[2]}s [{r[3]}] {r[4]}")
