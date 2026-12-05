"""เลือก 3 ตัวอย่างต่อระดับความเร็ว แล้วคำนวณค่าเฉลี่ย/SD ที่ใช้ในรายงาน (ตารางที่ 3.5-3.7)
อ่าน scope_measure.csv (จาก measure.py) และ ../../data/index.csv (ค่าจาก Motor Pilot)
ผลลัพธ์: stats3.json (ค่าเดียวกับที่ใส่ใน plot_bldc_lab23.m)"""
import os, csv, json, statistics as st
HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.normpath(os.path.join(HERE, '..', '..', 'data'))
P = 7  # pole pairs

# ภาพ Oscilloscope 3 ภาพต่อระดับ (ต้น / กลาง / ท้ายช่วงบันทึก, เห็นครบ 3 เฟส)
W = {'1_Fwd_1542rpm': ['Fwd1542_Waveform_02_2ms.png', 'Fwd1542_Waveform_08_2ms.png', 'Fwd1542_Waveform_12_1ms.png'],
     '2_Fwd_3582rpm': ['Fwd3582_Waveform_02_2ms.png', 'Fwd3582_Waveform_08_500us.png', 'Fwd3582_Waveform_12_500us.png'],
     '3_Fwd_6078rpm': ['Fwd6078_Waveform_02_1ms.png', 'Fwd6078_Waveform_06_1ms.png', 'Fwd6078_Waveform_08_1ms.png'],
     '4_Rev_1542rpm': ['Rev1542_Waveform_02_2ms.png', 'Rev1542_Waveform_06_1ms.png', 'Rev1542_Waveform_12_1ms.png'],
     '5_Rev_3582rpm': ['Rev3582_Waveform_02_2ms.png', 'Rev3582_Waveform_04_2ms.png', 'Rev3582_Waveform_06_2ms.png'],
     '6_Rev_6012rpm': ['Rev6012_Waveform_02_1ms.png', 'Rev6012_Waveform_04_1ms.png', 'Rev6012_Waveform_06_1ms.png']}
# หน้าจอ Motor Pilot 3 ภาพต่อระดับ (+3582 rpm มีเพียง 2 ภาพ)
MP = {'1_Fwd_1542rpm': ['Fwd1542_MotorPilot_02_1530rpm.png', 'Fwd1542_MotorPilot_04_1494rpm.png', 'Fwd1542_MotorPilot_06_1512rpm.png'],
      '2_Fwd_3582rpm': ['Fwd3582_MotorPilot_01_3252rpm.png', 'Fwd3582_MotorPilot_02_3450rpm.png'],
      '3_Fwd_6078rpm': ['Fwd6078_MotorPilot_01_5982rpm.png', 'Fwd6078_MotorPilot_02_6156rpm.png', 'Fwd6078_MotorPilot_03_5754rpm.png'],
      '4_Rev_1542rpm': ['Rev1542_MotorPilot_01_-1458rpm.png', 'Rev1542_MotorPilot_02_-1482rpm.png', 'Rev1542_MotorPilot_03_-1506rpm.png'],
      '5_Rev_3582rpm': ['Rev3582_MotorPilot_02_-3420rpm.png', 'Rev3582_MotorPilot_04_-3510rpm.png', 'Rev3582_MotorPilot_06_-3498rpm.png'],
      '6_Rev_6012rpm': ['Rev6012_MotorPilot_02_-5484rpm.png', 'Rev6012_MotorPilot_04_-5730rpm.png', 'Rev6012_MotorPilot_06_-5646rpm.png']}

sm = {r['file']: r for r in csv.DictReader(open(os.path.join(HERE, 'scope_measure.csv')))}
idx = {r['new_name']: r for r in csv.DictReader(open(os.path.join(DATA, 'index.csv'), encoding='utf-8-sig'))}
S = {}
for k in W:
    rr = [sm[f] for f in W[k]]
    f = [float(r['f_Hz']) for r in rr]
    l2 = [float(r['lag_CH1toCH2']) for r in rr]
    l3 = [float(r['lag_CH1toCH3']) for r in rr]
    mp = [int(idx[m]['motorpilot_speed_rpm']) for m in MP[k]]
    ref = int(idx[MP[k][0]]['speed_ref_rpm'])
    sg = 1 if ref > 0 else -1
    n = sg * 60 * st.mean(f) / P
    S[k] = dict(ref=ref, mp=mp, mp_mean=st.mean(mp), mp_sd=st.stdev(mp), f=f, f_mean=st.mean(f), f_sd=st.stdev(f),
                rpm_calc=n, err_vs_mp=(abs(n) - abs(st.mean(mp))) / abs(st.mean(mp)) * 100,
                lag12_mean=st.mean(l2), lag12_sd=st.stdev(l2), lag13_mean=st.mean(l3), lag13_sd=st.stdev(l3))
    print(f"{k}: f = {S[k]['f_mean']:.1f} ± {S[k]['f_sd']:.1f} Hz, n = {n:.0f} rpm, MP = {S[k]['mp_mean']:.0f} rpm, "
          f"err = {S[k]['err_vs_mp']:+.1f}%, CH1→CH2 = {S[k]['lag12_mean']:.0f}°, CH1→CH3 = {S[k]['lag13_mean']:.0f}°")
json.dump(S, open(os.path.join(HERE, 'stats3.json'), 'w'), indent=1, ensure_ascii=False)
