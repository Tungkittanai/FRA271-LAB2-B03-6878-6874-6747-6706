%% Plot_PowerTorque_20kHz_Scale.m
% พล็อตกราฟ Power vs. Torque (N*m) @ 20,000 Hz, PWM 100% (12V) พร้อมตัวเลขสเกลและป้ายกำกับที่ถูกต้อง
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

st_torque_nm = [];
for i = 1:numel(stall_files)
    if exist(stall_files{i}, 'file') == 2
        t = readtable(stall_files{i});
        s = t(t.Motor_Freq == target_freq & t.PWM_Percent == target_pwm, :);
        st_torque_nm = [st_torque_nm; double(s.Torque_Net_Ncm) / 100.0]; %#ok<AGROW>
    end
end

nl_omega = [];
for i = 1:numel(noload_files)
    if exist(noload_files{i}, 'file') == 2
        t = readtable(noload_files{i});
        s = t(t.Motor_Freq == target_freq & t.PWM_Percent == target_pwm, :);
        nl_omega = [nl_omega; abs(double(s.Omega_LPF))]; %#ok<AGROW>
    end
end

tau_st   = mean(st_torque_nm, 'omitnan');
w_nl     = mean(nl_omega, 'omitnan');
tau_star = tau_st / 2;
p_max    = (tau_st * w_nl) / 4;

tau_grid   = linspace(0, tau_st, 300);
omega_grid = w_nl * (1 - tau_grid / tau_st);
power_grid = tau_grid .* omega_grid;

fig = figure('Name', 'Power vs Torque @ 20000 Hz, PWM 100% (12V)', 'Color', 'white');
ax  = axes('Parent', fig, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', 'LineWidth', 1.2);
hold(ax, 'on'); box(ax, 'on');

dark_gray = [0.24 0.24 0.24];
fill_gray = [0.55 0.52 0.48];

patch(ax, [tau_grid, fliplr(tau_grid)], [power_grid, zeros(size(power_grid))], ...
    fill_gray, 'FaceAlpha', 0.32, 'EdgeColor', 'none', 'HandleVisibility', 'off');

plot(ax, tau_grid, power_grid, '-', 'Color', dark_gray, 'LineWidth', 2.8, ...
    'DisplayName', 'Power Curve P = \tau_L\cdot\omega (20,000 Hz, 100% PWM)');

plot(ax, [0, tau_star], [p_max, p_max], '--', 'Color', [0.15 0.15 0.15], ...
    'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(ax, [tau_star, tau_star], [0, p_max], '--', 'Color', [0.15 0.15 0.15], ...
    'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(ax, tau_star, p_max, 'o', 'Color', dark_gray, 'MarkerFaceColor', dark_gray, ...
    'MarkerSize', 7, 'HandleVisibility', 'off');

xlim(ax, [0, 0.17]);
ylim(ax, [0, p_max * 1.22]);

% จัดเรียงสเกลแกน X แบบบรรทัดเดียว (หลีกเลี่ยง \n เพื่อไม่ให้ป้ายไหลข้ามช่อง)
raw_x_ticks  = [0, 0.02 ,0.04,  0.06, 0.08, tau_star, 0.10, 0.12, tau_st, 0.16];
raw_x_labels = { ...
    '0', ...
    '0.02', ...
    '0.04', ...
    '0.06', ...
    '0.08', ...
    sprintf('\\tau_{ST}/2=%.4f', tau_star), ...
    '0.10', ...
    '0.12', ...
    sprintf('\\tau_{ST} = %.4f', tau_st), ...
    '0.16' ...
};
[x_ticks_sorted, x_idx] = sort(raw_x_ticks);
xticks(ax, x_ticks_sorted);
xticklabels(ax, raw_x_labels(x_idx));

% จัดเรียงสเกลแกน Y แบบบรรทัดเดียว
raw_y_ticks  = [0, 2, 4, 6, p_max, 10];
raw_y_labels = { ...
    '0', ...
    '2', ...
    '4', ...
    '6', ...
    sprintf('P_{max} = %.2f', p_max), ...
    '10' ...
};
[y_ticks_sorted, y_idx] = sort(raw_y_ticks);
yticks(ax, y_ticks_sorted);
yticklabels(ax, raw_y_labels(y_idx));

xlabel(ax, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontSize', 11.5);
ylabel(ax, 'Power P (\tau_L\cdot\omega)', 'Color', 'black', 'FontSize', 11.5);
title(ax, 'Motor Power vs. Torque Curve @ 20,000 Hz, PWM 100% (12V)', ...
    'Color', 'black', 'FontWeight', 'bold');

lgd = legend(ax, 'Location', 'northeast');
set(lgd, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black');

grid(ax, 'on');
grid(ax, 'minor');