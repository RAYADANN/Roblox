import numpy as np,scipy.io.wavfile as wf,os,json
from ana import fetch
from spec import CUR,V
SR=44100
def layer(l):
    try: sr,x=wf.read(fetch(l["id"]))
    except Exception as e: return None
    x=x.astype(float)/32768
    src=x[int(l["start"]*sr):]
    # playback speed: resample
    n=int(len(src)/l["speed"]); src=np.interp(np.arange(n)*l["speed"],np.arange(len(src)),src)
    n=min(n,int(l["len"]*SR)); y=src[:n].copy()
    f=int(0.08*SR); 
    if n>f: y[-f:]*=np.linspace(1,0,f)
    y*=l["vol"]
    return np.concatenate([np.zeros(int(l.get("delay",0)*SR)),y])
def mix(layers):
    parts=[layer(l) for l in layers]
    if any(p is None for p in parts): return None
    n=max(len(p) for p in parts); y=np.zeros(n)
    for p in parts: y[:len(p)]+=p
    return y
def loud(y):
    w=int(.1*SR); e=np.sqrt(np.convolve(y**2,np.ones(w)/w,'valid')); return 20*np.log10(e.max()+1e-9)
def onset(y):
    e=np.abs(y); return np.argmax(e>e.max()*0.1)/SR*1000
res={}
os.makedirs("prev",exist_ok=True)
for ev in V:
    c=mix(CUR[ev]); cl=loud(c) if c is not None else None
    res[ev]={"cur":cl,"cur_onset":onset(c) if c is not None else None,"v":[]}
    for k,(lab,ls) in enumerate(V[ev]):
        y=mix(ls)
        if y is None: res[ev]["v"].append(None); continue
        res[ev]["v"].append(dict(lab=lab,loud=loud(y),onset=onset(y),dur=len(y)/SR))
        wf.write(f"prev/{ev}_{'ABCD'[k]}.wav",SR,(np.clip(y,-1,1)*32767).astype(np.int16))
    if c is not None: wf.write(f"prev/{ev}_cur.wav",SR,(np.clip(c,-1,1)*32767).astype(np.int16))
for ev,r in res.items():
    print(ev,"cur",None if r["cur"] is None else f'{r["cur"]:.1f}dB onset {r["cur_onset"]:.0f}ms')
    for v in r["v"]: print("   ",v and f'{v["lab"]}: {v["loud"]:.1f}dB onset {v["onset"]:.0f}ms dur {v["dur"]:.2f}')
json.dump(res,open("res.json","w"),ensure_ascii=False,indent=1)
