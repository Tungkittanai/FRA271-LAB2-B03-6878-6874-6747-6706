FRA271 Lab 2.2 Stepper Motor - data and code

data/      raw data, 1 .mat file per run (struct R: t, w [rad/s, encoder], fe [Hz, STEP freq echo],
           w_cmd, cur, load, k = microstep divisor). Encoder sign is opposite to motor direction.
           E1a_k*        Exp 1a: 5 STEP/s, staircase, every mode
           E1b_k*_r*     Exp 1b: 60 rpm, every mode, 3 repeats
           E2_k*_r*      Exp 2: staircase 30-300 rpm, every mode, 3 repeats
           E3_k*_rpm*_r* Exp 3: start without ramp, modes 1/2/16, 3 repeats
           E4_k*_a*_r*   Exp 4: linear ramp 0-2000 rpm at a rpm/s, modes 1/2/16, 3 repeats
           run_log.txt   time of each run
code/      stepper_serial.m  MATLAB: send commands over COM3 (2 Mbaud) and log one run
           run_all.m         MATLAB: runs every experiment (resumable)
           analyze_stepper.py Python: analysis + figures -> results.json
                              usage: python analyze_stepper.py data out
           StepperXplorer.slx Simulink model (MotorXploer, edited: 5 Rx signals, scripted inputs)
figures/   figures used in the report
results.json  all numbers used in the report
report/    Lab2.2_Stepper_Report.docx (ReportFormat_2)
