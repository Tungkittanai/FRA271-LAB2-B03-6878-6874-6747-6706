%% Plot_TorqueSpeed_20kHz_12V.m
% พล็อตกราฟ Speed (No-Load) vs Torque (Stall, N*m) ที่ 20,000 Hz, PWM 100% (12V) แบบไม่มีลูกศรชี้
clear; clc; close all;

stall_files = { ...
    'Stall1_Display_20261124_230813.csv', ...
    'Stall2_Display_20261124_231758.csv', ...
    'Stall3_Display_20261124_233749.csv'  ...
    };

noload_files = { ...
    'NoLoad1_Display_20261125_002125.csv', ...
    'NoLoad2_Display_20261125_001229.csv', ...
    'NoLoad3_Display_20261125_003257.csv'  ...
    };

target_freq = 20000;
target_pwm  = 100;

% 1. ดึงข้อมูล Stall @ 20,000 Hz, PWM 100% และแปลง Torque เป็น N*m (หาร 100)
st_torque_nm = [];
for i = 1:numel(stall_files)
    if exist(stall_files{i}, 'file') == 2
        t = readtable(stall_files{i});
        s = t(t.Motor_Freq == target_freq & t.PWM_Percent == target_pwm, :);
        st_torque_nm = [st_torque_nm; double(s.Torque_Net_Ncm) / 100.0]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ Stall: %s', stall_files{i});
    end
end

% 2. ดึงข้อมูล No-Load @ 20,000 Hz, PWM 100%
nl_omega = [];
for i = 1:numel(noload_files)
    if exist(noload_files{i}, 'file') == 2
        t = readtable(noload_files{i});
        s = t(t.Motor_Freq == target_freq & t.PWM_Percent == target_pwm, :);
        nl_omega = [nl_omega; abs(double(s.Omega_LPF))]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ No-Load: %s', noload_files{i});
    end
end

if isempty(st_torque_nm) || isempty(nl_omega)
    error('ข้อมูล Stall หรือ No-Load ที่ 20,000 Hz, PWM 100%% ไม่ครบถ้วน');
end

tau_st_mean = mean(st_torque_nm, 'omitnan');
tau_st_std  = std(st_torque_nm, 0, 'omitnan');
w_nl_mean   = mean(nl_omega, 'omitnan');
w_nl_std    = std(nl_omega, 0, 'omitnan');

% 3. พล็อตกราฟพื้นหลังสีขาว Label สีดำ โดยไม่ใส่ลูกศรชี้จุด
fig = figure('Name', 'Torque/Speed Curve @ 20000 Hz, PWM 100% (12V)', 'Color', 'white');
ax  = axes('Parent', fig, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', 'LineWidth', 1.2);
hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on');

plot(ax, [0, tau_st_mean], [w_nl_mean, 0], '-', ...
    'Color', [0.11 0.37 0.54], 'LineWidth', 3.0, ...
    'DisplayName', 'Torque-Speed Curve @ 20 kHz, 100% PWM (12V)');

errorbar(ax, 0, w_nl_mean, w_nl_std, w_nl_std, 0, 0, 'o', ...
    'Color', [0.85 0.12 0.15], 'MarkerFaceColor', [0.85 0.12 0.15], ...
    'LineWidth', 1.5, 'MarkerSize', 8, ...
    'DisplayName', sprintf('No-Load Speed \\omega_{NL} = %.2f \\pm %.2f', w_nl_mean, w_nl_std));

errorbar(ax, tau_st_mean, 0, 0, 0, tau_st_std, tau_st_std, 's', ...
    'Color', [0.85 0.12 0.15], 'MarkerFaceColor', [0.85 0.12 0.15], ...
    'LineWidth', 1.5, 'MarkerSize', 8, ...
    'DisplayName', sprintf('Stall Torque \\tau_{ST} = %.4f \\pm %.4f N\\cdotm', tau_st_mean, tau_st_std));

xlim(ax, [0, tau_st_mean * 1.18]);
ylim(ax, [0, w_nl_mean * 1.18]);
xlabel(ax, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontSize', 11.5);
ylabel(ax, 'Speed \omega (Omega\_LPF)', 'Color', 'black', 'FontSize', 11.5);
title(ax, 'Motor Torque/Speed Curve @ 20,000 Hz, PWM 100% (12V)', ...
    'Color', 'black', 'FontWeight', 'bold');

lgd = legend(ax, 'Location', 'northeast');
set(lgd, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black');