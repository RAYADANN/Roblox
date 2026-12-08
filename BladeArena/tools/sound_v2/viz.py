import sys,numpy as np,scipy.io.wavfile as wf,scipy.signal as s,matplotlib
matplotlib.use('Agg');import matplotlib.pyplot as plt
from ana import fetch
out=sys.argv[1];ids=sys.argv[2:];n=len(ids)
fig,axs=plt.subplots(n,1,figsize=(12,1.6*n))
axs=np.atleast_1d(axs)
for ax,i in zip(axs,ids):
    sr,x=wf.read(fetch(i));x=x.astype(float)/32768;x=x[:int(sr*2.5)]
    f,t,S=s.spectrogram(x,sr,nperseg=512,noverlap=384)
    ax.pcolormesh(t,f,10*np.log10(S+1e-14),shading='auto',vmin=-110,vmax=-30,cmap='magma');ax.set_ylim(0,16000);ax.set_xlim(0,2.5)
    env=np.sqrt(np.convolve(x**2,np.ones(220)/220,'same'))[::50];db=20*np.log10(env+1e-6)
    ax2=ax.twinx();ax2.plot(np.arange(len(db))*50/sr,db,'c',lw=.8);ax2.set_ylim(-70,0)
    ax.set_title(i,fontsize=8,loc='left',pad=1);ax.set_xticks(np.arange(0,2.51,0.1));ax.tick_params(labelsize=6);ax2.tick_params(labelsize=6)
plt.tight_layout();plt.savefig(out,dpi=60)
