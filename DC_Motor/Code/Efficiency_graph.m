%% Plot_Efficiency_20kHz_12V.m
% พล็อตกราฟ Efficiency (%) vs. Torque (N*m) @ 20,000 Hz, PWM 100% (12V) ตามสมการในสไลด์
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
v_in        = 12.0;

st_tau_nm = [];
st_curr_a = [];
for i = 1:numel(stall_files)
    if exist(stall_files{i}, 'file') == 2
        t = readtable(stall_files{i});
        s = t(t.Motor_Freq == target_freq & t.PWM_Percent == target_pwm, :);
        st_tau_nm = [st_tau_nm; double(s.Torque_Net_Ncm) / 100.0]; %#ok<AGROW>
        st_curr_a = [st_curr_a; abs(double(s.Current_Net_A))];      %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ Stall: %s', stall_files{i});
    end
end

nl_omega = [];
nl_curr_a = [];
for i = 1:numel(noload_files)
    if exist(noload_files{i}, 'file') == 2
        t = readtable(noload_files{i});
        s = t(t.Motor_Freq == target_freq & t.PWM_Percent == target_pwm, :);
        nl_omega  = [nl_omega; abs(double(s.Omega_LPF))];      %#ok<AGROW>
        nl_curr_a = [nl_curr_a; abs(double(s.Current_Net_A))]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ No-Load: %s', noload_files{i});
    end
end

if isempty(st_tau_nm) || isempty(nl_omega)
    error('ข้อมูล Stall หรือ No-Load ที่ 20,000 Hz, PWM 100%% ไม่ครบถ้วน');
end

tau_st = mean(st_tau_nm, 'omitnan');
i_st   = mean(st_curr_a, 'omitnan');
w_nl   = mean(nl_omega, 'omitnan');
i_nl   = mean(nl_curr_a, 'omitnan');

% คำนวณประสิทธิภาพ eta(tau_L) ตามสมการ P_out / P_in ในสไลด์
tau_vals = linspace(1e-6, tau_st, 500);
p_out    = -(w_nl / tau_st) .* (tau_vals .^ 2) + w_nl .* tau_vals;
p_in     = ((i_st - i_nl) / tau_st) .* tau_vals .* v_in + i_nl .* v_in;
eta_pct  = (p_out ./ p_in) * 100.0;

[eta_max, idx_max] = max(eta_pct);
tau_eta_star = tau_vals(idx_max);

fprintf('Max Efficiency = %.2f%% at tau_L = %.4f N*m (tau_ST = %.4f N*m)\n', ...
    eta_max, tau_eta_star, tau_st);

% พล็อตกราฟพื้นหลังสีขาว ตัวอักษรสีดำ
fig = figure('Name', 'Efficiency vs Torque @ 20000 Hz, PWM 100% (12V)', 'Color', 'white');
ax  = axes('Parent', fig, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', 'LineWidth', 1.2);
hold(ax, 'on'); box(ax, 'on');

plot(ax, tau_vals, eta_pct, '-', 'Color', [0.12 0.31 0.17], 'LineWidth', 2.8, ...
    'DisplayName', 'Efficiency \eta(\tau_L) = P_{out}/P_{in} (20 kHz, 100% PWM, 12V)');

plot(ax, [tau_eta_star, tau_eta_star], [0, eta_max], '--k', 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(ax, [0, tau_eta_star], [eta_max, eta_max], '--k', 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(ax, tau_eta_star, eta_max, 'o', 'Color', [0.12 0.31 0.17], ...
    'MarkerFaceColor', [0.12 0.31 0.17], 'MarkerSize', 7, 'HandleVisibility', 'off');

xlim(ax, [0, 0.17]);
ylim(ax, [0, max(eta_max * 1.25, 25)]);

% จัดเรียงสเกลแกน X แบบบรรทัดเดียว (หลีกเลี่ยง \n เพื่อไม่ให้ป้ายไหลข้ามช่อง)
raw_x_ticks  = [0, 0.02, tau_eta_star,0.06, 0.08, 0.10, 0.12, tau_st, 0.16];
raw_x_labels = { ...
    '0', ...
    '0.02', ...
    sprintf('\\tau_\\eta^* = %.4f', tau_eta_star), ...
    '0.06', ...
    '0.08', ...
    '0.10', ...
    '0.12', ...
    sprintf('\\tau_{ST} = %.4f', tau_st), ...
    '0.16' ...
};
[x_ticks_sorted, x_idx] = sort(raw_x_ticks);
xticks(ax, x_ticks_sorted);
xticklabels(ax, raw_x_labels(x_idx));

% จัดเรียงสเกลแกน Y แบบบรรทัดเดียว
raw_y_ticks  = [0, 10, 20, 30, eta_max, 40];
raw_y_labels = { ...
    '0', ...
    '10', ...
    '20', ...
    '30', ...
    sprintf('%.2f%%', eta_max), ...
    '40' ...
};
[y_ticks_sorted, y_idx] = sort(raw_y_ticks);
yticks(ax, y_ticks_sorted);
yticklabels(ax, raw_y_labels(y_idx));

xlabel(ax, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontSize', 11.5);
ylabel(ax, 'Efficiency \eta (%)', 'Color', 'black', 'FontSize', 11.5);
title(ax, 'Motor Efficiency vs. Torque Curve @ 20,000 Hz, PWM 100% (12V)', ...
    'Color', 'black', 'FontWeight', 'bold');

lgd = legend(ax, 'Location', 'northeast');
set(lgd, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black');

grid(ax, 'on');
grid(ax, 'minor');
