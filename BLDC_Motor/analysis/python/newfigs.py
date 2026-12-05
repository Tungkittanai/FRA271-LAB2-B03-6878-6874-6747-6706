import os
HERE=os.path.dirname(os.path.abspath(__file__))
DATA=os.path.normpath(os.path.join(HERE,'..','..','data'))
FIG=os.path.join(HERE,'figures'); os.makedirs(FIG,exist_ok=True)
import json, csv
from PIL import Image, ImageDraw, ImageFont
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np

ORG = DATA + '/'
FR = ORG + '0_ForReport/'
OUT = FIG + '/'
fb = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
plt.rcParams.update({'font.size': 11, 'axes.spines.top': False, 'axes.spines.right': False})

LV = [('1_Fwd_1542rpm', '+1542'), ('2_Fwd_3582rpm', '+3582'), ('3_Fwd_6078rpm', '+6078'),
      ('4_Rev_1542rpm', '-1542'), ('5_Rev_3582rpm', '-3582'), ('6_Rev_6012rpm', '-6012')]
names = ['Fwd1542', 'Fwd3582', 'Fwd6078', 'Rev1542', 'Rev3582', 'Rev6012']

def label(im, t):
    o = Image.new('RGB', (im.width, im.height + 36), 'white')
    ImageDraw.Draw(o).text((8, 6), t, fill='black', font=fb); o.paste(im, (0, 36)); return o

def grid(tiles, cols, pad=12):
    w, h = tiles[0].size; rows = (len(tiles) + cols - 1) // cols
    g = Image.new('RGB', (cols * w + (cols - 1) * pad, rows * h + (rows - 1) * pad), 'white')
    for i, t in enumerate(tiles):
        g.paste(t, ((i % cols) * (w + pad), (i // cols) * (h + pad)))
    return g

order = [0, 3, 1, 4, 2, 5]  # rows: speed level, cols: fwd / rev
# A. Motor Pilot grid (first selected sample of each level)
M=[('1_Fwd_1542rpm','Fwd1542_MotorPilot_02_1530rpm','+1542'),('4_Rev_1542rpm','Rev1542_MotorPilot_02_-1482rpm','-1542'),
   ('2_Fwd_3582rpm','Fwd3582_MotorPilot_02_3450rpm','+3582'),('5_Rev_3582rpm','Rev3582_MotorPilot_02_-3420rpm','-3582'),
   ('3_Fwd_6078rpm','Fwd6078_MotorPilot_01_5982rpm','+6078'),('6_Rev_6012rpm','Rev6012_MotorPilot_02_-5484rpm','-6012')]
tiles=[label(Image.open(f'{ORG}{g}/MotorPilot/{f}.png').convert('RGB').crop((230,262,740,735)),f'({"abcdef"[i]}) Ref {t} rpm') for i,(g,f,t) in enumerate(M)]
grid(tiles, 2).save(OUT + 'fig_mp_grid.png')
S = json.load(open(os.path.join(HERE,'stats.json')))

# B. zoom grid
tiles = []
for i in order:
    im = Image.open(f'{FR}Fig{i+1}c_{names[i]}rpm_Zoom.png').convert('RGB').crop((30, 35, 735, 545))
    tiles.append(label(im, f'({"abcdef"[order.index(i)]}) {LV[i][1]} rpm'))
grid(tiles, 2).save(OUT + 'fig_zoom_grid.png')

# C. PWM 50us low vs high speed
a = Image.open(ORG + '1_Fwd_1542rpm/Scope_PWM/Fwd1542_PWM_02_50us.png').convert('RGB')
b = Image.open(ORG + '6_Rev_6012rpm/Scope_PWM/Rev6012_PWM_01_50us.png').convert('RGB')
grid([label(a, '(a) +1542 rpm, 50 us/div'), label(b, '(b) -6012 rpm, 50 us/div')], 2).save(OUT + 'fig_pwm_compare.png')

# D. speed comparison bars
keys = [k for k, _ in LV]
ref = np.array([abs(S[k]['ref']) for k in keys]); mp = np.array([abs(S[k]['mp_mean']) for k in keys])
mpsd = np.array([S[k]['mp_sd'] for k in keys]); calc = np.array([abs(S[k]['rpm_calc']) for k in keys])
csd = np.array([S[k]['f_sd'] * 60 / 7 for k in keys])
x = np.arange(6); w = 0.26
fig, ax = plt.subplots(figsize=(8, 3.8))
ax.bar(x - w, ref, w, label='Speed Reference', color='#BBBBBB')
ax.bar(x, mp, w, yerr=mpsd, capsize=3, label='Motor Pilot (mean ± SD)', color='#2F6DB5')
ax.bar(x + w, calc, w, yerr=csd, capsize=3, label='60f/7 from scope (mean ± SD)', color='#E08A1E')
ax.set_xticks(x, [l for _, l in LV]); ax.set_xlabel('Speed Reference (rpm)'); ax.set_ylabel('|Speed| (rpm)')
ax.legend(frameon=False, fontsize=9, loc='upper left'); fig.tight_layout(); fig.savefig(OUT + 'fig_speed_compare.png', dpi=200); plt.close()

# E. phase shift
l12 = [S[k]['lag12'] for k in keys]; l13 = [S[k]['lag13'] for k in keys]
s12 = [S[k]['lag12_sd'] for k in keys]; s13 = [S[k]['lag13_sd'] for k in keys]
fig, ax = plt.subplots(figsize=(8, 3.6))
ax.errorbar(x - 0.08, l12, s12, fmt='o', capsize=4, color='#2F6DB5', label='CH1 → CH2')
ax.errorbar(x + 0.08, l13, s13, fmt='s', capsize=4, color='#B5379E', label='CH1 → CH3')
for v in (120, 240): ax.axhline(v, ls='--', color='gray', lw=1)
ax.text(5.45, 122, '120°', color='gray', fontsize=9); ax.text(5.45, 242, '240°', color='gray', fontsize=9)
ax.axvline(2.5, color='k', lw=0.6)
ax.text(1, 275, 'Forward: 1→2→3', ha='center'); ax.text(4, 275, 'Reverse: 1→3→2', ha='center')
ax.set_xticks(x, [l for _, l in LV]); ax.set_ylim(90, 290); ax.set_xlim(-0.5, 5.8)
ax.set_xlabel('Speed Reference (rpm)'); ax.set_ylabel('Phase shift (°)')
ax.legend(frameon=False, fontsize=9, loc='center left', bbox_to_anchor=(0.0, 0.5))
fig.tight_layout(); fig.savefig(OUT + 'fig_phase_bar.png', dpi=200); plt.close()

# F. speed vs time from scope
rows = list(csv.DictReader(open(os.path.join(HERE,'scope_measure.csv'))))
def sec(t): t = int(t); return t // 10000 * 3600 + t // 100 % 100 * 60 + t % 100
fig, axs = plt.subplots(1, 2, figsize=(8.4, 3.4), sharey=False)
cols = ['#2F6DB5', '#E08A1E', '#3A9A4A']
for j, (side, ks) in enumerate([('Forward', keys[:3]), ('Reverse', keys[3:])]):
    ax = axs[j]
    for c, k in zip(cols, ks):
        r = [q for q in rows if q['folder'] == k]
        tt = list(range(1, len(r) + 1))
        n = [float(q['f_Hz']) * 60 / 7 for q in r]
        lab = dict(LV)[k]
        ax.plot(tt, n, 'o-', ms=4, color=c, label=f'Ref {lab}')
        ax.axhline(abs(S[k]['ref']), color=c, ls=':', lw=1)
    ax.set_title(side, fontsize=11); ax.set_xlabel('Capture order (image no.)'); ax.set_xticks(range(1, 14, 2))
    ax.set_ylabel('|n| = 60f/7 (rpm)'); ax.legend(frameon=False, fontsize=8, loc='center right', bbox_to_anchor=(1, 0.7)); ax.set_ylim(1000, 6500)
fig.tight_layout(); fig.savefig(OUT + 'fig_speed_time.png', dpi=200); plt.close()

# G. ZC positions
fall = [29.1, 27.5, 31.2, 33.0, 21.5, 27.5, 19.9]; rise = [18.2, 28.3, 9.7, 15.1, 10.9, 22.0]
fig, ax = plt.subplots(figsize=(7, 2.8))
ax.axvspan(0, 60, color='#EEEEEE'); ax.axvline(30, ls='--', color='k', lw=1)
ax.scatter(fall, [1] * 7, color='#2F6DB5', s=40, zorder=3); ax.scatter(rise, [0] * 6, color='#E08A1E', s=40, zorder=3)
ax.errorbar(np.mean(fall), 1.25, xerr=np.std(fall, ddof=1), fmt='D', color='#2F6DB5', capsize=4)
ax.errorbar(np.mean(rise), 0.25, xerr=np.std(rise, ddof=1), fmt='D', color='#E08A1E', capsize=4)
ax.set_yticks([0, 1], ['Rising (A)', 'Falling (C)']); ax.set_ylim(-0.5, 1.6); ax.set_xlim(0, 60)
ax.set_xlabel('ZC position after start of floating segment (electrical °)')
ax.text(30.6, 1.45, 'theory 30°', fontsize=9); ax.text(59, -0.4, 'commutation at 60°', ha='right', fontsize=9)
fig.tight_layout(); fig.savefig(OUT + 'fig_zc_positions.png', dpi=200); plt.close()
print('ok')
