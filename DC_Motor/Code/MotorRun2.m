%% MotorSweep_Displays_Ready.m - กวาด PWM (% x 65535), Freq และ Dir โดยอ่านสดจาก Display ของ MotorXploer
clear; clc;

model_name = 'MotorXploer';

% =========================================================================
% 1. ชื่อบล็อกจริงจากหน้าโมเดล MotorXploer
% =========================================================================
blk_pwm        = [model_name '/PWM Range'];
blk_freq       = [model_name '/Motor Frequency'];

blk_lc_lpf     = [model_name '/Display9'];     % LoadCell(Low-Pass)
blk_weight_g   = [model_name '/Display8'];     % Weight (g)
blk_torque_ncm = [model_name '/Display7'];     % Torque (N*cm)
blk_curr_calcu = [model_name '/Display6'];     % Current(Calcu)
blk_curr_lpf   = [model_name '/Display5'];     % Current(Load-Pass)
blk_omega_lpf  = [model_name '/Display11'];    % omega(Low-Pass)
blk_pwm_echo   = [model_name '/Display3'];     % PWM Range (echo)

% เพิ่มใหม่จากภาพล่าสุด
blk_omega_raw  = [model_name '/Display'];      % Motor Angular Velocity (ดิบ)
blk_curr_pa1   = [model_name '/Display2'];     % Current (PA1) (ดิบ)

% =========================================================================
% 2. ตั้งค่าการกวาด โฟลเดอร์เซฟ เวลาพัก และความปลอดภัย
% =========================================================================
save_dir         = pwd;                        % โฟลเดอร์เซฟไฟล์ CSV
dir_list         = [1];                    % -1 = ทิศลบ, 1 = ทิศบวก (แก้เป็น [-1] หรือ [1] ได้)
freq_list        = [20000];% ความถี่มอเตอร์ (Hz)
pwm_percent_list = 0:10:100;      % เปอร์เซ็นต์ Duty (0..100%)
pwm_max_val      = 65535;                      % สเกลเต็ม 65535
pwm_round        = true;                       % ปัดเป็นจำนวนเต็มไหม

settle_time_s    = 1.0;                        % เวลาให้สัญญาณนิ่งต่อสเต็ป (วินาที)
n_samples        = 10;                          % จำนวนครั้งที่อ่านเฉลี่ยต่อจุด
sample_dt_s      = 0.001;                       % ระยะห่างระหว่างการอ่านแต่ละครั้ง (วินาที)
max_loadcell_val = 24000;                       % เพดานตัดความปลอดภัยของ LoadCell

cool_low_s       = 5;                          % PWM <= 35%
cool_mid_s       = 5;                          % PWM 40% - 70%
cool_high_s      = 5;                         % PWM > 70%
cool_freq_s      = 5;                         % พักช่วงเปลี่ยนความถี่

if exist(save_dir, 'dir') ~= 7
    mkdir(save_dir);
end

% =========================================================================
% 3. เตรียมโมเดล เริ่มรันต่อเนื่อง และวัด Baseline (PWM = 0)
% =========================================================================
if ~bdIsLoaded(model_name)
    load_system(model_name);
end

set_param(blk_pwm,  'Value', '0');
set_param(blk_freq, 'Value', num2str(freq_list(1)));
set_param(model_name, 'StopTime', 'inf');
set_param(model_name, 'SimulationCommand', 'start');

fprintf('โฟลเดอร์เซฟไฟล์: %s\n', save_dir);
fprintf('เริ่มเชื่อมต่อและวัด Baseline (PWM = 0)...\n');
pause(2.5);

rto_lc     = get_rto_safe(blk_lc_lpf);
rto_wt     = get_rto_safe(blk_weight_g);
rto_trq    = get_rto_safe(blk_torque_ncm);
rto_curr   = get_rto_safe(blk_curr_calcu);
rto_clpf   = get_rto_safe(blk_curr_lpf);
rto_omega  = get_rto_safe(blk_omega_lpf);
rto_echo   = get_rto_safe(blk_pwm_echo);
rto_om_raw = get_rto_safe(blk_omega_raw);
rto_pa1    = get_rto_safe(blk_curr_pa1);

base_lc   = read_rto_mean(rto_lc,   10, sample_dt_s);
base_wt   = read_rto_mean(rto_wt,   10, sample_dt_s);
base_trq  = read_rto_mean(rto_trq,  10, sample_dt_s);
base_curr = read_rto_mean(rto_curr, 10, sample_dt_s);

fprintf('Baseline -> LC_LPF: %.3f | Wt(g): %.3f | Trq(N*cm): %.5f | Curr(A): %.4f\n\n', ...
    base_lc, base_wt, base_trq, base_curr);

results = [];

% =========================================================================
% 4. ลูปกวาด Dir -> Frequency -> PWM Percent (x 65535)
% =========================================================================
try
    for d_idx = 1:numel(dir_list)
        dir_val = sign(dir_list(d_idx));
        if dir_val == 0, dir_val = 1; end

        for f_idx = 1:numel(freq_list)
            freq_val = freq_list(f_idx);
            set_param(blk_freq, 'Value', num2str(freq_val));
            fprintf('=== Dir=%+d | Frequency = %g Hz (Freq %d/%d) ===\n', ...
                dir_val, freq_val, f_idx, numel(freq_list));
            pause(0.5);

            for p_idx = 1:numel(pwm_percent_list)
                pct = pwm_percent_list(p_idx);
                mag = (abs(double(pct)) / 100.0) * pwm_max_val;
                if pwm_round
                    mag = round(mag);
                end
                pwm_cmd = max(min(dir_val * mag, pwm_max_val), -pwm_max_val);

                fprintf('  [Dir=%+d | Freq=%g Hz] Duty=%g%% (cmd=%g)\n', ...
                    dir_val, freq_val, pct, pwm_cmd);

                set_param(blk_pwm, 'Value', num2str(pwm_cmd, '%.10g'));
                pause(settle_time_s);

                lc_val     = read_rto_mean(rto_lc,     n_samples, sample_dt_s);
                wt_raw     = read_rto_mean(rto_wt,     n_samples, sample_dt_s);
                trq_raw    = read_rto_mean(rto_trq,    n_samples, sample_dt_s);
                curr_raw   = read_rto_mean(rto_curr,   n_samples, sample_dt_s);
                clpf_val   = read_rto_mean(rto_clpf,   n_samples, sample_dt_s);
                omega_val  = read_rto_mean(rto_omega,  n_samples, sample_dt_s);
                echo_val   = read_rto_mean(rto_echo,   n_samples, sample_dt_s);
                om_raw_val = read_rto_mean(rto_om_raw, n_samples, sample_dt_s);
                pa1_val    = read_rto_mean(rto_pa1,    n_samples, sample_dt_s);

                % ตัด PWM เป็น 0 ทันทีเพื่อลดความร้อนสะสม
                set_param(blk_pwm, 'Value', '0');

                wt_net   = wt_raw   - base_wt;
                trq_net  = trq_raw  - base_trq;
                curr_net = curr_raw - base_curr;

                fprintf('    -> LC_LPF: %.2f | Wt_Net: %.2f g | Trq_Net: %.5f N*cm | Curr_Net: %.4f A | Omega_LPF: %.2f | Omega_Raw: %.2f | PA1: %.1f\n', ...
                    lc_val, wt_net, trq_net, curr_net, omega_val, om_raw_val, pa1_val);

                results = [results; dir_val, freq_val, pct, mag, pwm_cmd, echo_val, ...
                    lc_val, wt_raw, wt_net, trq_raw, trq_net, curr_raw, curr_net, ...
                    clpf_val, pa1_val, omega_val, om_raw_val]; %#ok<AGROW>

                if ~isnan(lc_val) && abs(lc_val) >= max_loadcell_val
                    warning('LoadCell แตะ %.1f หยุดกวาด Duty ของความถี่นี้เพื่อความปลอดภัย!', lc_val);
                    break;
                end

                if p_idx < numel(pwm_percent_list)
                    if pct <= 35
                        cool_time = cool_low_s;
                    elseif pct <= 70
                        cool_time = cool_mid_s;
                    else
                        cool_time = cool_high_s;
                    end
                    fprintf('    พักระบายความร้อน %d วินาที...\n', cool_time);
                    pause(cool_time);
                end
            end

            if f_idx < numel(freq_list)
                fprintf('  พักช่วงเปลี่ยนความถี่ %d วินาที...\n', cool_freq_s);
                pause(cool_freq_s);
            end
        end
    end
catch ME
    try set_param(blk_pwm, 'Value', '0'); catch, end
    try set_param(model_name, 'SimulationCommand', 'stop'); catch, end
    rethrow(ME);
end

try set_param(blk_pwm, 'Value', '0'); catch, end
try set_param(model_name, 'SimulationCommand', 'stop'); catch, end

% =========================================================================
% 5. บันทึกไฟล์ CSV
% =========================================================================
var_names = {'Dir', 'Motor_Freq', 'PWM_Percent', 'PWM_Mag', 'PWM_Cmd', 'PWM_Echo', ...
             'LoadCell_LPF', 'Weight_Raw_g', 'Weight_Net_g', ...
             'Torque_Raw_Ncm', 'Torque_Net_Ncm', ...
             'Current_Raw_A', 'Current_Net_A', 'Current_LPF', 'Current_PA1_Raw', ...
             'Omega_LPF', 'Omega_Raw'};
T = array2table(results, 'VariableNames', var_names);
disp(T);

filename = sprintf('MotorSweep_Display_%s.csv', datestr(now, 'yyyymmdd_HHMMSS'));
full_filepath = fullfile(save_dir, filename);
writetable(T, full_filepath);

fprintf('\nบันทึกไฟล์เสร็จสิ้น!\nตำแหน่งไฟล์: %s\n', full_filepath);

% =========================================================================
% Helper Functions
% =========================================================================
function rto = get_rto_safe(blk_path)
    rto = [];
    try
        if getSimulinkBlockHandle(blk_path) ~= -1
            rto = get_param(blk_path, 'RuntimeObject');
        end
    catch
        rto = [];
    end
end

function avg_v = read_rto_mean(rto, n_samp, dt_s)
    avg_v = NaN;
    if isempty(rto), return; end
    buf = [];
    for k = 1:n_samp
        try
            d = double(rto.InputPort(1).Data);
            if ~isempty(d) && isfinite(d(1))
                buf(end+1) = d(1); %#ok<AGROW>
            end
        catch
        end
        if dt_s > 0 && k < n_samp
            pause(dt_s);
        end
    end
    if ~isempty(buf)
        avg_v = mean(buf);
    end
end