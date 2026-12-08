import numpy as np, json
exec(open('rough_c.py').read().split('out = {}')[0])
px, pz = nodes[:, 0], nodes[:, 2]
d = np.hypot(np.diff(px), np.diff(pz)); s = np.r_[0, np.cumsum(d)]
ss = np.arange(0, s[-1], 2.0); x = np.interp(ss, s, px); z = np.interp(ss, s, pz)
y = Z0 - z
h = samp(x, z)
k = 4
c = np.r_[np.zeros(k), h[2*k:] - 2*h[k:-k] + h[:-2*k], np.zeros(k)]
for a in range(0, 12100, 500):
    m = (y >= a) & (y < a + 500)
    if m.sum() < 10: continue
    cc = np.abs(c[m]); r = h[m] - gaussian_filter1d(h, 20)[m]
    # spectrum of residual
    rr = r - r.mean(); f = np.abs(np.fft.rfft(rr)); fr = np.fft.rfftfreq(len(rr), 2.0)
    wl = 1 / fr[1:][np.argmax(f[1:])]
    print(f'y {a:5d}: curv mean {cc.mean():.2f} p95 {np.percentile(cc,95):.2f}  resid std {r.std():.2f}  dominant wl {wl:.0f}')
