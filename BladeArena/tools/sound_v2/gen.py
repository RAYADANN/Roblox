import json
from spec import CUR,V
from render import mix,loud
T={"throw":-14,"hit":-16,"headshot":-14,"kill":-12,"death":-11,"match_end":-10,"ui_click":-22,"case_open":-10,"tick":-22,"respawn":-16}
NAMES={"throw":"Бросок","hit":"Попадание","headshot":"Хедшот","kill":"Убийство","death":"Смерть","match_end":"Конец матча","ui_click":"Клик UI","case_open":"Открытие кейса","tick":"Отсчёт","respawn":"Респаун"}
out={}
def lua_layers(ls,g):
    return "{"+", ".join(f'{{id={l["id"]}, start={l["start"]:g}, len={l["len"]:g}, vol={min(3,round(l["vol"]*g,3)):g}, speed={l["speed"]:g}, delay={l.get("delay",0):g}}}' for l in ls)+"}"
rows=[];final=[]
for ev in V:
    vs=[("ТЕКУЩИЙ",CUR[ev],1.0)]
    for lab,ls in V[ev]:
        y=mix(ls); g=10**((T[ev]-loud(y))/20) if y is not None else 1
        vs.append((lab,ls,g))
        final.append((ev,lab,ls,g))
    body=",\n\t\t".join(f'{{label="{lab}", layers={lua_layers(ls,g)}}}' for lab,ls,g in vs)
    rows.append(f'\t{{key="{ev}", name="{NAMES[ev]}", variants={{\n\t\t{body}\n\t}}}}')
open("showcase_data.lua","w").write("return {\n"+",\n".join(rows)+"\n}\n")
json.dump([dict(ev=e,lab=l,layers=[dict(x,vol=round(x["vol"]*g,3)) for x in ls]) for e,l,ls,g in final],open("final.json","w"),ensure_ascii=False,indent=0)
