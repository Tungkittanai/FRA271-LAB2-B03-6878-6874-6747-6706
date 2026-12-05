"""Lab 2.2 Stepper - analysis of all runs saved by stepper_serial.m
Usage: python3 -I analyze.py <data_dir> <out_dir>
"""
import sys, os, glob, re, json
import numpy as np
import scipy.io as sio
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

DATA, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
N = 200
SIGN = -1.0                      # encoder counts opposite to motor direction
KS = [1, 2, 4, 8, 16, 32]
MODE = {1: "Full", 2: "Half", 4: "1/4", 8: "1/8", 16: "1/16", 32: "1/32"}
COL = {1: "#1f4e79", 2: "#2e86c1", 4: "#17a589", 8: "#d4ac0d", 16: "#ca6f1e", 32: "#943126"}
plt.rcParams.update({"font.size": 10, "axes.grid": True, "grid.alpha": .3,
                     "figure.dpi": 150, "savefig.bbox": "tight"})


def load(name):
    f = os.path.join(DATA, name + ".mat")
    if not os.path.exists(f):
        return None
    R = sio.loadmat(f, squeeze_me=True, struct_as_record=False)["R"]
    n = len(np.atleast_1d(R.t))
    t_raw = np.asarray(R.t, float)
    fs = (n - 1) / (t_raw[-1] - t_raw[0])          # board streams at ~1 kHz
    t = t_raw[0] + np.arange(n) / fs                 # uniform time base
    w = SIGN * np.asarray(R.w, float)
    fe = np.asarray(R.fe, float)
    k = int(R.k)
    wc = 2 * np.pi * fe / (N * k)
    return dict(t=t, w=w, fe=fe, k=k, wc=wc, fs=fs,
                th=np.cumsum(w) / fs, thc=np.cumsum(wc) / fs,
                cur=np.asarray(R.cur, float))


def win(d, a, b):
    return (d["t"] >= a) & (d["t"] < b)


res = {}

# ---------------- EXP 1a : staircase ----------------
e1a = {}
fig, axs = plt.subplots(2, 3, figsize=(10, 4.4))
for ax, k in zip(axs.flat, KS):
    d = load(f"E1a_k{k}")
    if d is None:
        continue
    m = win(d, 0, 6)
    th = np.degrees(d["th"][m] - d["th"][m][0])
    thc = np.degrees(d["thc"][m] - d["thc"][m][0])
    tt = d["t"][m]
    ax.plot(tt, thc, color="0.6", lw=1, label="commanded")
    ax.plot(tt, th, color=COL[k], lw=1.2, label="encoder")
    nsteps = 5 * 6
    step_meas = th[-1] / nsteps
    e1a[k] = dict(step_theory=1.8 / k, step_meas=step_meas,
                  err_pct=100 * (step_meas - 1.8 / k) / (1.8 / k),
                  total_deg=th[-1], total_theory=thc[-1])
    ax.set_title(f"{MODE[k]} (k={k}): {step_meas:.4f}°/step (theory {1.8/k:.4f}°)", fontsize=9)
    ax.set_xlim(0, 2 if k <= 2 else 6)
    if k in (1, 8):
        ax.set_ylabel("angle [deg]")
for ax in axs[1]:
    ax.set_xlabel("time [s]")
axs[0, 0].legend(fontsize=8)
fig.suptitle("Exp 1a - Rotor angle at 5 STEP pulses/s (staircase motion)")
fig.savefig(f"{OUT}/E1a_staircase.png"); plt.close(fig)
res["E1a"] = e1a

# ---------------- EXP 1b : 60 rpm ripple ----------------
e1b = {}
fig, ax = plt.subplots(figsize=(8, 3.6))
for k in KS:
    vals = []
    for r in (1, 2, 3):
        d = load(f"E1b_k{k}_r{r}")
        if d is None:
            continue
        m = win(d, 2, 6.9)
        w = d["w"][m]
        # 50 ms moving average removes encoder quantisation (0.77 rad/s/count at 1 kHz)
        ws = np.convolve(w, np.ones(50) / 50, mode="valid")
        vals.append([w.mean(), ws.std(), ws.max() - ws.min()])
        if r == 1 and k in (1, 2, 4, 32):
            w2 = np.convolve(w, np.ones(100) / 100, mode="valid")
            tt = d["t"][m][:len(w2)]
            ax.plot(tt - tt[0], w2, color=COL[k], lw=1, label=MODE[k])
    v = np.array(vals)
    if len(v):
        e1b[k] = dict(mean_w=v[:, 0].mean(), mean_w_sd=v[:, 0].std(ddof=1) if len(v) > 1 else 0,
                      ripple_sd=v[:, 1].mean(), ripple_sd_sd=v[:, 1].std(ddof=1) if len(v) > 1 else 0,
                      ripple_pp=v[:, 2].mean(), n=len(v))
ax.axhline(2 * np.pi, color="k", ls="--", lw=.8, label="theory 6.283")
ax.set_xlabel("time [s]"); ax.set_ylabel("ω [rad/s] (100 ms avg)")
ax.set_title("Exp 1b - Speed at 60 rpm in every drive mode (rep 1)")
ax.legend(ncol=4, fontsize=8)
fig.savefig(f"{OUT}/E1b_speed_60rpm.png"); plt.close(fig)
if e1b:
    fig, ax = plt.subplots(figsize=(5.5, 2.6))
    ks = [k for k in KS if k in e1b]
    ax.bar([MODE[k] for k in ks], [e1b[k]["ripple_sd"] for k in ks],
           yerr=[e1b[k]["ripple_sd_sd"] for k in ks], color=[COL[k] for k in ks], capsize=4)
    ax.set_ylabel("speed ripple SD [rad/s]")
    ax.set_title("Exp 1b - Speed ripple at 60 rpm (mean ± SD, 3 runs)")
    fig.savefig(f"{OUT}/E1b_ripple.png"); plt.close(fig)
res["E1b"] = e1b

# ---------------- EXP 2 : frequency vs speed ----------------
rpm = np.array([30, 60, 120, 180, 240, 300])
e2 = {}
fig, (a1, a2) = plt.subplots(1, 2, figsize=(10, 3.5))
for k in KS:
    M = []
    for r in (1, 2, 3):
        d = load(f"E2_k{k}_r{r}")
        if d is None:
            continue
        row = []
        for j in range(len(rpm)):
            m = win(d, 3 * j + 1.0, 3 * j + 2.9)
            row.append(d["w"][m].mean())
        M.append(row)
    if not M:
        continue
    M = np.array(M)
    f = rpm * N * k / 60
    wth = 2 * np.pi * f / (N * k)
    mu, sd = M.mean(0), (M.std(0, ddof=1) if len(M) > 1 else np.zeros(len(rpm)))
    valid = np.abs(mu - wth) / wth < 0.05          # points where the rotor stayed in sync
    slope, icpt = np.polyfit(f[valid], mu[valid], 1) if valid.sum() >= 2 else (np.nan, np.nan)
    ss_res = ((mu[valid] - (slope * f[valid] + icpt)) ** 2).sum(); ss_tot = ((mu[valid] - mu[valid].mean()) ** 2).sum()
    e2[k] = dict(f=f.tolist(), w_mean=mu.tolist(), w_sd=sd.tolist(), w_theory=wth.tolist(),
                 err_pct=(100 * (mu - wth) / wth).tolist(),
                 slope=slope, slope_theory=2 * np.pi / (N * k),
                 slope_err_pct=100 * (slope - 2 * np.pi / (N * k)) / (2 * np.pi / (N * k)),
                 r2=1 - ss_res / ss_tot, n=len(M), valid=valid.tolist(), M=M.tolist())
    a1.errorbar(f, mu, yerr=sd, fmt="o", ms=3, color=COL[k], capsize=2, label=MODE[k])
    a1.plot(f, wth, color=COL[k], lw=.8, ls="--")
    a2.errorbar(f / k, mu, yerr=sd, fmt="o", ms=3, color=COL[k], capsize=2, label=MODE[k])
a1.set_xscale("log"); a1.set_xlabel("STEP frequency f [Hz] (log)"); a1.set_ylabel("ω [rad/s]")
a1.set_title("Exp 2 - ω vs f (dashed = 2πf/(N·k))"); a1.legend(fontsize=8)
ff = np.linspace(0, 1000, 10)
a2.plot(ff, 2 * np.pi * ff / N, "k--", lw=.8, label="theory 2π(f/k)/N")
a2.set_xlabel("full-step equivalent frequency f/k [Hz]"); a2.set_ylabel("ω [rad/s]")
a2.set_title("All modes collapse onto one line"); a2.legend(fontsize=8)
fig.savefig(f"{OUT}/E2_freq_vs_speed.png"); plt.close(fig)
res["E2"] = e2

# ---------------- EXP 3 : start without ramp ----------------
lv = [150, 225, 300, 375, 450, 525, 600, 675, 750, 900, 1050]
e3 = {}
fig, ax = plt.subplots(figsize=(6.5, 3.0))
for k in (1, 2, 16):
    ratio = np.full((3, len(lv)), np.nan)
    for r in (1, 2, 3):
        for j, v in enumerate(lv):
            d = load(f"E3_k{k}_rpm{v}_r{r}")
            if d is None:
                continue
            m = win(d, 1.0, 1.95)
            ratio[r - 1, j] = d["w"][m].mean() / (2 * np.pi * v / 60)
    ok = ratio > 0.95
    pullin = []
    for r in range(3):
        if np.all(np.isnan(ratio[r])):
            continue
        good = [lv[j] for j in range(len(lv)) if ok[r, j]]
        # highest level such that it and all lower levels started
        lim = 0
        for j in range(len(lv)):
            if ok[r, j]:
                lim = lv[j]
            else:
                break
        pullin.append(lim)
    e3[k] = dict(levels=lv, ratio_mean=np.nanmean(ratio, 0).tolist(),
                 pullin_each=pullin, pullin_mean=float(np.mean(pullin)) if pullin else None,
                 pullin_sd=float(np.std(pullin, ddof=1)) if len(pullin) > 1 else 0)
    ax.errorbar(lv, np.nanmean(ratio, 0), yerr=np.nanstd(ratio, 0), fmt="-o", ms=3,
                color=COL[k], capsize=2, label=MODE[k])
ax.axhline(1, color="k", lw=.8, ls="--")
ax.set_xlabel("commanded speed at start [rpm]"); ax.set_ylabel("ω_measured / ω_command")
ax.set_ylim(-0.1, 1.2)
ax.set_title("Exp 3 - Start without ramp: 1 = followed, <1 = lost steps")
ax.legend(fontsize=8)
fig.savefig(f"{OUT}/E3_pullin.png"); plt.close(fig)
res["E3"] = e3

# ---------------- EXP 4 : acceleration vs loss-step ----------------
acc = [100, 200, 500, 1000, 2000, 5000]
e4 = {}
for k in (1, 2, 16):
    L = np.full((3, len(acc)), np.nan); S = np.zeros((3, len(acc)), bool)
    for r in (1, 2, 3):
        for j, a in enumerate(acc):
            d = load(f"E4_k{k}_a{a}_r{r}")
            if d is None:
                continue
            T = 2000 / a
            m = win(d, 0, T)
            t, w, wc = d["t"][m], d["w"][m], d["wc"][m]
            ws = np.convolve(w, np.ones(20) / 20, mode="same")
            sync = (wc > 5) & (ws >= 0.8 * wc)
            # loss speed = commanded speed at the last sample where the rotor was still in sync
            L[r - 1, j] = wc[np.nonzero(sync)[0][-1]] * 60 / (2 * np.pi) if sync.any() else 0.0
            # low-speed stall: was the rotor out of sync for > 50 ms below 150 rpm?
            low = (wc > 5) & (wc * 60 / (2 * np.pi) < 150) & ~sync
            S[r - 1, j] = low.sum() > 50
    Lz = np.where(L > 0, L, np.nan)
    e4[k] = dict(acc=acc, loss_rpm=L.tolist(), low_stall=S.tolist(), median=np.nanmedian(Lz, 0).tolist(), n_nosync=(L == 0).sum(0).tolist(),
                 mean=[float(np.nanmean(c[np.isfinite(c)])) if np.isfinite(c).any() else None for c in L.T],
                 sd=[float(np.nanstd(c[np.isfinite(c)], ddof=1)) if np.isfinite(c).sum() > 1 else 0 for c in L.T])
fig, ax = plt.subplots(figsize=(6.5, 3.0))
off = {1: 0.93, 2: 1.0, 16: 1.07}
for k in e4:
    L = np.array(e4[k]["loss_rpm"], dtype=float)
    for r in range(L.shape[0]):
        ax.scatter(np.array(acc) * off[k], L[r], s=16, color=COL[k], alpha=.8, label=MODE[k] if r == 0 else None)
    ax.plot(np.array(acc) * off[k], np.nanmedian(L, 0), color=COL[k], lw=1, alpha=.7)
ax.set_xscale("log"); ax.set_xlabel("acceleration [rpm/s] (log)")
ax.set_ylabel("speed at loss of step [rpm]")
ax.set_title("Exp 4 - Loss-step speed vs acceleration (dots = each run, line = median)")
ax.legend(fontsize=8)
fig.savefig(f"{OUT}/E4_accel_loss.png"); plt.close(fig)
fig, axs = plt.subplots(1, 2, figsize=(10, 3.0))
for ax, nm, ttl in zip(axs, ["E4_k1_a500_r1", "E4_k16_a500_r1"], ["Full step, 500 rpm/s", "1/16 step, 500 rpm/s"]):
    d = load(nm)
    if d is None:
        continue
    m = win(d, -0.3, 4.2)
    ws = np.convolve(d["w"], np.ones(20) / 20, mode="same")
    ax.plot(d["t"][m], d["wc"][m] * 60 / (2 * np.pi), "k--", lw=1, label="commanded")
    ax.plot(d["t"][m], ws[m] * 60 / (2 * np.pi), color=COL[d["k"]], lw=1, label="encoder (20 ms avg)")
    ax.set_xlabel("time [s]"); ax.set_ylabel("speed [rpm]"); ax.set_title("Exp 4 - " + ttl); ax.legend(fontsize=8)
fig.savefig(f"{OUT}/E4_example_trace.png"); plt.close(fig)
res["E4"] = e4


def clean(o):
    if isinstance(o, dict):
        return {str(k): clean(v) for k, v in o.items()}
    if isinstance(o, (list, tuple)):
        return [clean(v) for v in o]
    if isinstance(o, (np.floating, float)):
        return None if not np.isfinite(o) else round(float(o), 5) if abs(o) < 1e6 else "inf"
    if isinstance(o, np.integer):
        return int(o)
    return o


json.dump(clean(res), open(f"{OUT}/results.json", "w"), indent=1)
print(json.dumps(clean(res), indent=1)[:6000])
