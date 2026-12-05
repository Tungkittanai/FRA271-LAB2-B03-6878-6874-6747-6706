# Lab 2.3 Brushless DC Motor (BLDC)

มอเตอร์ A2212 13T 1000KV (7 คู่ขั้ว) ขับแบบ 6-Step Sensorless (Back-EMF Sensing) ด้วย NUCLEO-G474RE + X-NUCLEO-IHM08M1
ควบคุมผ่าน Motor Pilot (ST MCSDK 6.4.2) และวัดแรงดัน 3 เฟสด้วย Oscilloscope Micsig (20 V/div, probe 10X)

## โครงสร้าง
```
firmware/              BLDC_Explorer.bin (โปรแกรมที่ลงบอร์ด), BLDC_Explorer.stwb6 (โปรเจกต์ MC Workbench)
data/                  ภาพจากการทดลอง แยกตามระดับความเร็ว
  1_Fwd_1542rpm ... 6_Rev_6012rpm/
    MotorPilot/        หน้าจอ Motor Pilot (ชื่อไฟล์มีค่า Mechanical Speed)
    Scope_Waveform/    ภาพ Oscilloscope หลายคาบ (ใช้หาความถี่และ Phase Shift)
    Scope_Zoom/        ภาพซูมประมาณหนึ่งคาบ (ใช้ดูรูป Trapezoidal และ Zero Crossing)
    Scope_PWM/         ภาพสัญญาณ PWM
  index.csv            รายการไฟล์ทั้งหมด เวลาที่ถ่าย Speed Reference และค่า Motor Pilot
analysis/
  python/              อ่านค่าจากภาพ Oscilloscope
    measure.py         หาคาบ (Autocorrelation) และ Phase Shift (Cross-correlation) ของทุกภาพ -> scope_measure.csv
    zc.py              หาตำแหน่ง Zero Crossing ในภาพซูม (fit เส้นตรงช่วงลอย ตัดระดับ V_bus/2)
    select_samples.py  เลือก 3 ตัวอย่างต่อระดับ และคำนวณค่าเฉลี่ย/SD -> stats3.json (ค่าในตารางที่ 3.5-3.7)
    rebuild.py         ทำรูปที่ใช้ภาพ Oscilloscope (รูปที่ 3.3, 3.8, 3.10, 3.12)
    newfigs.py         ทำรูปกริดภาพ (รูปที่ 3.2, 3.4, 3.13)
  matlab/
    plot_bldc_lab23.m  คำนวณความเร็ว 60f/7, fit ความชัน, % error และพล็อตกราฟ (รูปที่ 3.5, 3.6, 3.7, 3.9, 3.11)
    MATLAB_Figures/    กราฟที่ได้จาก MATLAB
```

## วิธีรัน
```
pip install -r analysis/python/requirements.txt
python analysis/python/measure.py        # -> scope_measure.csv
python analysis/python/select_samples.py # -> stats3.json
python analysis/python/zc.py
```
จากนั้นเปิด `analysis/matlab/plot_bldc_lab23.m` ใน MATLAB แล้วกด Run กราฟจะถูกบันทึกใน `MATLAB_Figures/`

## ผลหลัก
- ความเร็วจากความถี่ BEMF: n = 60f/7 ความชันที่ fit ได้ 8.442 rpm/Hz (ทฤษฎี 8.571 rpm/Hz, ต่าง 1.5%)
- Phase Shift ประมาณ 120° / 240° ลำดับเฟสทิศบวก CH1 → CH2 → CH3 ทิศลบ CH1 → CH3 → CH2
- Zero Crossing ขอบขาลงเกิดที่ 27.1° ± 4.8° ของช่วงลอย (ทฤษฎี 30°)
