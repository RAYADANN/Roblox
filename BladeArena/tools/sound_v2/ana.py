import sys,os,gzip,io,subprocess,urllib.request,numpy as np,scipy.signal as s
D="/home/claude/sv2/dl"
def fetch(i):
    w=f"{D}/{i}.wav"
    if os.path.exists(w): return w
    raw=urllib.request.urlopen(f"https://assetdelivery.roblox.com/v1/asset/?id={i}",timeout=30).read()
    if raw[:2]==b"\x1f\x8b": raw=gzip.decompress(raw)
    src=f"{D}/{i}.src"; open(src,"wb").write(raw)
    subprocess.run(["ffmpeg","-v","error","-y","-i",src,"-ac","1","-ar","44100",w],check=True)
    return w
def feat(i):
    import scipy.io.wavfile as wf
    sr,x=wf.read(fetch(i)); x=x.astype(float)/32768; dur=len(x)/sr
    env=np.sqrt(np.convolve(x**2,np.ones(441)/441,'same')); pk=env.max(); ip=env.argmax()
    on=np.argmax(env>pk*0.1); att=(ip-on)/sr*1000
    db=20*np.log10(env/pk+1e-9)
    after=np.where(db[ip:]>-20)[0]; d20=(after[-1] if len(after) else 0)/sr
    after=np.where(db[ip:]>-40)[0]; d40=(after[-1] if len(after) else 0)/sr
    f,P=s.welch(x[on:on+int(sr*min(0.4,dur))] if dur>0.05 else x,sr,nperseg=2048)
    cen=(f*P).sum()/P.sum(); low=P[f<250].sum()/P.sum()*100
    flat=np.exp(np.mean(np.log(P+1e-20)))/np.mean(P)
    pks,_=s.find_peaks(10*np.log10(P+1e-20),prominence=15); top=sorted(pks,key=lambda p:-P[p])[:3]
    return dict(id=i,dur=dur,peak=20*np.log10(np.abs(x).max()+1e-9),lead=on/sr*1000,att=att,d20=d20,d40=d40,cen=cen,low=low,tonal=1-flat,tones=[int(f[p]) for p in top])
def fmt(r): return f"{r['id']}: dur={r['dur']:.2f}s lead={r['lead']:.0f}ms att={r['att']:.0f}ms tail-20dB={r['d20']:.2f}s tail-40dB={r['d40']:.2f}s cent={r['cen']:.0f}Hz low<250={r['low']:.0f}% tonal={r['tonal']:.2f} peaks={r['tones']} pk={r['peak']:.1f}dBFS"
if __name__=="__main__":
    for i in sys.argv[1:]:
        try: print(fmt(feat(i)))
        except Exception as e: print(i,"ERR",e)
