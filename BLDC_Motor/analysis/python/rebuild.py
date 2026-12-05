import os
HERE=os.path.dirname(os.path.abspath(__file__))
DATA=os.path.normpath(os.path.join(HERE,'..','..','data'))
FIG=os.path.join(HERE,'figures'); os.makedirs(FIG,exist_ok=True)
from PIL import Image, ImageDraw, ImageFont
import numpy as np
R=DATA
fb=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',26)
fm=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22)
import csv
PX={r['file']:float(r['P_px']) for r in csv.DictReader(open(os.path.join(HERE,'scope_measure.csv')))}
PX.update({'Fwd6078_Zoom_01_200us.png':355,'Rev6012_Zoom_23_200us.png':370})
def load(p):
    import os
    a=np.asarray(Image.open(p).convert('RGB')).copy()
    Pf=PX[os.path.basename(p)]
    k=int(np.ceil(126/Pf)); sh=int(round(Pf*k))
    s0=554-sh if 554-sh>=33 else 554+sh
    a[84:162,554:678]=a[84:162,s0:s0+124]
    return Image.fromarray(a)
def panel(path,marks,title):
    im=load(path).crop((30,80,740,410)); sc=2
    im=im.resize((im.width*sc,im.height*sc),Image.LANCZOS); d=ImageDraw.Draw(im)
    for n,(x,col) in enumerate(marks,1):
        X=(x-30)*sc; d.line([(X,0),(X,im.height)],fill=col,width=3)
        d.ellipse([(X-18,im.height-46),(X+18,im.height-10)],fill=col)
        w=d.textlength(str(n),font=fm); d.text((X-w/2,im.height-42),str(n),fill='black',font=fm)
    out=Image.new('RGB',(im.width,im.height+48),'white'); ImageDraw.Draw(out).text((10,10),title,fill='black',font=fb); out.paste(im,(0,48)); return out
Y,C,M='#ffe066','#5ee7f0','#ff6bf0'
a=panel(f'{R}/3_Fwd_6078rpm/Scope_Zoom/Fwd6078_Zoom_01_200us.png',[(205,Y),(322,C),(443,M)],'(a) Forward, Ref +6078 rpm:  CH1 → CH2 → CH3')
b=panel(f'{R}/6_Rev_6012rpm/Scope_Zoom/Rev6012_Zoom_23_200us.png',[(353,Y),(478,M),(593,C)],'(b) Reverse, Ref -6012 rpm:  CH1 → CH3 → CH2')
out=Image.new('RGB',(a.width,a.height+b.height+16),'white'); out.paste(a,(0,0)); out.paste(b,(0,a.height+16)); out.save(FIG+'/fig_phase_order.png')
G=[('1_Fwd_1542rpm','Fwd1542_Waveform_08_2ms','+1542 rpm (2 ms/div)'),('4_Rev_1542rpm','Rev1542_Waveform_06_1ms','-1542 rpm (1 ms/div)'),
   ('2_Fwd_3582rpm','Fwd3582_Waveform_08_500us','+3582 rpm (500 us/div)'),('5_Rev_3582rpm','Rev3582_Waveform_04_2ms','-3582 rpm (2 ms/div)'),
   ('3_Fwd_6078rpm','Fwd6078_Waveform_06_1ms','+6078 rpm (1 ms/div)'),('6_Rev_6012rpm','Rev6012_Waveform_04_1ms','-6012 rpm (1 ms/div)')]
ft=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',20)
tiles=[]
for g,f,t in G:
    im=load(f'{R}/{g}/Scope_Waveform/{f}.png').crop((30,80,740,420))
    tl=Image.new('RGB',(im.width,im.height+34),'white'); ImageDraw.Draw(tl).text((8,6),t,fill='black',font=ft); tl.paste(im,(0,34)); tiles.append(tl)
w,h=tiles[0].size; gap=12
grid=Image.new('RGB',(2*w+gap,3*h+2*gap),'white')
for i,tl in enumerate(tiles): grid.paste(tl,((i%2)*(w+gap),(i//2)*(h+gap)))
grid.save(FIG+'/fig_waveform_grid.png')
# trapezoid annotated
src=f'{R}/3_Fwd_6078rpm/Scope_Zoom/Fwd6078_Zoom_01_200us.png'
im=load(src); W,H=im.size; sc=2
im=im.resize((W*sc,H*sc),Image.LANCZOS); d=ImageDraw.Draw(im)
fnt=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22)
fs=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',19)
def br(x0,x1,y,txt,col):
    x0*=sc;x1*=sc;y*=sc
    d.line([(x0,y),(x1,y)],fill=col,width=3); d.line([(x0,y-8),(x0,y+8)],fill=col,width=3); d.line([(x1,y-8),(x1,y+8)],fill=col,width=3)
    for i,t in enumerate(txt.split('\n')):
        w=d.textlength(t,font=fs); d.text(((x0+x1)/2-w/2,y+10+i*22),t,fill=col,font=fs)
Yb=148
br(205,265,Yb,'A: Floating\nBEMF rising','#ffe066')
br(265,385,Yb,'B: Conducting (+)\nhigh-side PWM 70 kHz','#ffe066')
br(385,440,Yb,'C: Floating\nBEMF falling','#ffe066')
br(440,560,Yb,'D: Conducting (-)\nlow-side ON, 0 V','#ffe066')
for x,col in [(205,Y),(322,C),(443,M)]:
    d.line([(x*sc,40*sc),(x*sc,470*sc)],fill=col,width=2)
# zero-crossing: Vbus/2 reference and ZC markers on CH1
ymid=111.5
for xa in range(205,445,6): d.line([(xa*sc,ymid*sc),((xa+3)*sc,ymid*sc)],fill='#ffffff',width=2)
d.text((448*sc,(ymid-9)*sc),'Vbus/2 ≈ 6 V',fill='#ffffff',font=fs)
for xz,lab in [(223,'ZC↑'),(416,'ZC↓')]:
    X=xz*sc;Yy=ymid*sc
    d.line([(X-12,Yy-12),(X+12,Yy+12)],fill='#ff3b30',width=5); d.line([(X-12,Yy+12),(X+12,Yy-12)],fill='#ff3b30',width=5)
    d.text((X-22,Yy-44),lab,fill='#ff3b30',font=fnt)
d.rectangle([(208*sc,262*sc),(560*sc,338*sc)],fill='#000000')
d.text((214*sc,266*sc),'CH1 → CH2: 117 px ≈ 118°',fill=C,font=fnt)
d.text((214*sc,290*sc),'CH1 → CH3: 238 px ≈ 241°',fill=M,font=fnt)
d.text((214*sc,314*sc),'1 electrical period = 355 px = 1.42 ms (≈ 704 Hz)',fill='#ffffff',font=fnt)
im.save(FIG+'/fig_trapezoid_annotated.png')
Image.open(f'{R}/1_Fwd_1542rpm/Scope_PWM/Fwd1542_PWM_01_5us.png').convert('RGB').save(FIG+'/fig_pwm_5us.png')
