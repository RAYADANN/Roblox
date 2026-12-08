import sys, numpy as np, scipy.io.wavfile as w, scipy.signal as s, matplotlib
matplotlib.use('Agg'); import matplotlib.pyplot as plt
fn,t0,t1,out=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]),sys.argv[4]
marks=[float(m) for m in sys.argv[5:]]
sr,x=w.read(fn); x=x.astype(float)/32768; x=x[int(t0*sr):int(t1*sr)]
f,t,S=s.spectrogram(x,sr,nperseg=1024,noverlap=896)
fig,ax=plt.subplots(2,1,figsize=(16,7),sharex=True,gridspec_kw={'height_ratios':[3,1]})
ax[0].pcolormesh(t+t0,f,10*np.log10(S+1e-12),shading='auto',vmin=-110,vmax=-40,cmap='magma'); ax[0].set_ylim(0,16000)
env=np.sqrt(np.convolve(x**2,np.ones(441)/441,'same'))[::100]
ax[1].plot(np.arange(len(env))*100/sr+t0,20*np.log10(env+1e-6)); ax[1].set_ylim(-70,-10)
for m in marks:
    for a in ax: a.axvline(m,color='cyan',lw=1)
ax[1].set_xticks(np.arange(int(t0),int(t1)+1,0.5)); ax[1].grid(alpha=.3)
plt.tight_layout(); plt.savefig(out,dpi=70)
