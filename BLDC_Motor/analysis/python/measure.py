import os
HERE=os.path.dirname(os.path.abspath(__file__))
DATA=os.path.normpath(os.path.join(HERE,'..','..','data'))
FIG=os.path.join(HERE,'figures'); os.makedirs(FIG,exist_ok=True)
import os, csv, numpy as np
from PIL import Image
ROOT=DATA
idx=list(csv.DictReader(open(f'{ROOT}/index.csv',encoding='utf-8-sig')))
X0,X1=33,733
import os
TH=int(os.environ.get("TH","3"))
def masks(a):
    r,g,b=a[...,0],a[...,1],a[...,2]
    return [(r>150)&(g>150)&(b<100),(r<100)&(g>150)&(b>150),(r>150)&(g<100)&(b>150)]
def prof(m): return (m[40:470,X0:X1].sum(0)>TH).astype(float)
def parab(y,i):
    if 0<i<len(y)-1:
        a,b,c=y[i-1],y[i],y[i+1]; d=a-2*b+c
        off=0.5*(a-c)/d if d!=0 else 0
        return i+max(-1,min(1,off))
    return i
def period(h):
    h=h-h.mean()
    if h.std()==0: return None
    ac=np.correlate(h,h,'full')[len(h)-1:]/np.dot(h,h)
    z=np.argmax(ac<0)
    if z==0: return None
    p0=z+np.argmax(ac[z:len(h)//2+z])
    if ac[p0]<0.3: return None
    # check half-period harmonic: if peak near 2*p0 much stronger, ok we take p0 anyway then refine
    # use furthest multiple k with good peak for precision
    best=parab(ac,p0); k=1
    for kk in range(2,20):
        c=int(round(kk*p0))
        if c+3>=len(h)*0.7: break
        w=ac[c-3:c+4]; j=c-3+int(np.argmax(w))
        if ac[j]<0.3: break
        best=parab(ac,j)/kk; k=kk
    return best,k
def lagdeg(h1,h2,P):
    a=h1-h1.mean(); b=h2-h2.mean(); n=len(a)
    L=np.arange(0,int(P)+2)
    v=np.array([np.dot(a[:n-l],b[l:])/(n-l) for l in L])
    i=int(np.argmax(v)); return (parab(v,i)/P*360)%360
out=[]
for r in idx:
    if r['type']!='Scope_Waveform': continue
    p=f"{ROOT}/{r['folder']}/{r['type']}/{r['new_name']}"
    a=np.asarray(Image.open(p).convert('RGB')).astype(int)
    hs=[prof(m) for m in masks(a)]
    tdiv=float(r['time_per_div'].replace('ms','e-3').replace('us','e-6'))
    Ps=[period(h) for h in hs]
    good=[x for x in Ps if x]
    if not good: continue
    # use the largest fundamental (avoid half-period error), require consistency
    Pm=max(x[0] for x in good)
    cons=[x[0] for x in good if abs(x[0]-Pm)/Pm<0.05]
    P=float(np.mean(cons))
    fe=1/(P*tdiv/50)
    lags=[lagdeg(hs[0],hs[1],P), lagdeg(hs[0],hs[2],P)] if all(h.std()>0 for h in hs) else [None,None]
    out.append([r['folder'],r['new_name'],r['time_HHMMSS'],r['time_per_div'],f"{P:.2f}",len(cons),f"{fe:.1f}",
                f"{lags[0]:.0f}" if lags[0] is not None else '', f"{lags[1]:.0f}" if lags[1] is not None else ''])
with open(os.path.join(HERE,'scope_measure.csv'),'w',newline='') as fh:
    w=csv.writer(fh); w.writerow(['folder','file','time','tdiv','P_px','n_ch','f_Hz','lag_CH1toCH2','lag_CH1toCH3']); w.writerows(out)
for o in out: print(o)
