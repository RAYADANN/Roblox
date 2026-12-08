import sys, numpy as np, scipy.io.wavfile as w, scipy.signal as s
fn,t0,t1=sys.argv[1],float(sys.argv[2]),float(sys.argv[3])
sr,x=w.read(fn); x=x.astype(float)/32768; x=x[int(t0*sr):int(t1*sr)]
f,t,S=s.stft(x,sr,nperseg=1024,noverlap=768); M=np.abs(S)
flux=np.maximum(0,np.diff(np.log1p(M*50),axis=1)).sum(0)
thr=np.median(flux)+2.5*np.std(flux)
pk,_=s.find_peaks(flux,height=thr,distance=8)
rms=np.sqrt((M**2).mean(0))
for p in pk:
    tt=t[p+1]; seg=M[:,p+1:p+12]; spec=seg.mean(1); cen=(f*spec).sum()/spec.sum()
    # decay length: frames until rms drops below 30% of peak
    r=rms[p+1:]; pkv=r[:4].max(); d=np.argmax(r<0.3*pkv) if (r<0.3*pkv).any() else len(r)
    lo=spec[f<300].sum()/spec.sum()
    print(f"{t0+tt:7.2f}s flux={flux[p]:6.1f} db={20*np.log10(pkv+1e-9):6.1f} cent={cen:6.0f}Hz low%={lo*100:4.0f} decay~{d*256/sr*1000:4.0f}ms")
