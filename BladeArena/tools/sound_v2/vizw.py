import sys,numpy as np,scipy.io.wavfile as wf,scipy.signal as s,matplotlib
matplotlib.use('Agg');import matplotlib.pyplot as plt
out=sys.argv[1];fs=sys.argv[2:];n=len(fs)
fig,axs=plt.subplots(n,1,figsize=(10,1.5*n));axs=np.atleast_1d(axs)
for ax,fn in zip(axs,fs):
    sr,x=wf.read(fn);x=x.astype(float)/32768
    x=np.concatenate([x,np.zeros(max(0,int(sr*1.8)-len(x)))])[:int(sr*1.8)]
    f,t,S=s.spectrogram(x,sr,nperseg=512,noverlap=384)
    ax.pcolormesh(t,f,10*np.log10(S+1e-14),shading='auto',vmin=-110,vmax=-30,cmap='magma');ax.set_ylim(0,16000)
    env=np.sqrt(np.convolve(x**2,np.ones(220)/220,'same'))[::50];ax2=ax.twinx();ax2.plot(np.arange(len(env))*50/sr,20*np.log10(env+1e-6),'c',lw=.8);ax2.set_ylim(-70,0)
    ax.set_title(fn.split('/')[-1],fontsize=8,loc='left',pad=1);ax.tick_params(labelsize=6);ax2.tick_params(labelsize=6)
plt.tight_layout();plt.savefig(out,dpi=60)
