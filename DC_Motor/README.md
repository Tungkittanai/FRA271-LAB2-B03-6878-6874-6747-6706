# Lab 2.1 DC Motor

มอเตอร์ DC บนบอร์ด MotorXplorer ควบคุมและเก็บข้อมูลด้วย Simulink (`MotorXploer.slx`, Waijung) ผ่าน Nucleo STM32G474RE
รายละเอียดแนวคิดของโปรแกรมอยู่ในภาคผนวก ก ของรายงาน

## โครงสร้าง
```
MotorXploer.slx      โมเดล Simulink ที่ใช้สั่งมอเตอร์และอ่านค่า Speed, Current, Load cell
Code/                สคริปต์ MATLAB
  MotorRun2.m          กวาด PWM, ความถี่ PWM และทิศทาง แล้วบันทึกค่าจาก MotorXploer
  Characteristic.m     Motor Characteristic Curve รวม (Speed, Current, Power, Efficiency vs Torque) ที่ 12 V, 20 kHz
  Speed_Torque_Graph.m Speed vs Torque
  CurrentTorque.m      Current vs Torque
  Power.m              Power vs Torque
  Efficiency_graph.m   Efficiency vs Torque
  All_PWM.m            Characteristic Curve ที่ PWM 30/50/80/100%
  Speed_PWM.m          Speed และ Current เทียบ Duty Cycle
  BodeRPM.m            Bode plot ของ Low-Pass Filter (fc = 15 Hz) สำหรับความเร็ว
  FFT.m                FFT ของสัญญาณความเร็ว
  Mode_Sign.m          เปรียบเทียบ Drive Mode (Sign-Magnitude / Lock Anti-phase)
CurrentTest/         ข้อมูล Calibrate Hall current sensor (.mat) และ LoadcellTest.xlsx
LoadCell2/           ข้อมูล Calibrate Load cell
MotorDATA/           ข้อมูลการทดลองหลัก
  NoLoad/  Stall/  NoLoad_Stall/  Drive_Mode/
```

## วิธีรัน
เปิดไฟล์ใน `Code/` ด้วย MATLAB แล้วกด Run (ต้องอยู่ในโฟลเดอร์ที่มีไฟล์ข้อมูลที่สคริปต์เรียก หรือแก้ path ต้นไฟล์)
การเก็บข้อมูลใหม่ต้องติดตั้ง Waijung และต่อบอร์ดก่อนรัน `MotorXploer.slx` / `MotorRun2.m`
