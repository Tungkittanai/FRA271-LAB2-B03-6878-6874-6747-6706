import os
HERE=os.path.dirname(os.path.abspath(__file__))
DATA=os.path.normpath(os.path.join(HERE,'..','..','data'))
FIG=os.path.join(HERE,'figures'); os.makedirs(FIG,exist_ok=True)
import numpy as np
from PIL import Image
R=DATA
def mask(a,ch):
    r,g,b=a[...,0],a[...,1],a[...,2]
    return {'Y':(r>110)&(g>110)&(b<90)&(abs(r-g)<70),'C':(r<110)&(g>130)&(b>130),'M':(r>130)&(g<110)&(b>130)}[ch]
def ymin(M,x,yr):
    yy=np.where(M[yr[0]:yr[1],x])[0]
    return yy.min()+yr[0] if len(yy) else None
def zc(path,P,starts):
    a=np.asarray(Image.open(path).convert('RGB')).astype(int)
    out=[]
    for ch,s,yr in starts:
        M=mask(a,ch); px=P/360
        Bx=range(int(s+70*px),int(s+170*px)); top=np.median([ymin(M,x,yr) for x in Bx if ymin(M,x,yr) is not None])
        Dx=range(int(s+250*px),min(733,int(s+350*px)))
        base=np.median([np.median(np.where(M[yr[0]:yr[1],x])[0])+yr[0] for x in Dx if M[yr[0]:yr[1],x].any()]) if len(Dx)>5 else None
        if base is None: continue
        mid=(base+top)/2
        for kind,a0,a1 in [('rise',0,60),('fall',180,240)]:
            x0=s+a0*px; x1=s+a1*px
            if x1>733: continue
            xs=[];ys=[]
            for x in range(int(x0+4*px),int(x1-2*px)):
                y=ymin(M,x,yr)
                if y is not None and y<base-2: xs.append(x); ys.append(y)
            if len(xs)<8: continue
            p=np.polyfit(xs,ys,1); xz=(mid-p[1])/p[0]
            out.append((ch,kind,round((xz-x0)/px,1),round(base-top,1)))
    return out
F=[(f'{R}/3_Fwd_6078rpm/Scope_Zoom/Fwd6078_Zoom_01_200us.png',355,[('Y',205,(80,140)),('C',322,(190,250)),('M',443,(330,400)),('M',87,(330,400))]),
   (f'{R}/6_Rev_6012rpm/Scope_Zoom/Rev6012_Zoom_23_200us.png',370,[('Y',353,(80,140)),('M',108,(330,400)),('C',230,(190,250)),('M',478,(330,400))])]
allv=[]
for f,P,st in F:
    o=zc(f,P,st); print(f.split('/')[-1],o); allv+= [v[2] for v in o]
print('mean',np.mean(allv),'sd',np.std(allv,ddof=1),'n',len(allv))
