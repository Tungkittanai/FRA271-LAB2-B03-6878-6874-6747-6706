%% CurrentTorque_WithTstValue.m
% พล็อตกราฟ Current vs Torque @ 20,000 Hz แสดงค่าตัวเลข tau_ST พร้อมเส้นประดิ่ง
clear; clc; close all;

stall_files = { ...
    'Stall1_Display_20261124_230813.csv', ...
    'Stall2_Display_20261124_231758.csv', ...
    'Stall3_Display_20261124_233749.csv'  ...
};

target_freq = 20000;
all_sub = table();

for i = 1:numel(stall_files)
    if exist(stall_files{i}, 'file') == 2
        t = readtable(stall_files{i});
        s = t(t.Motor_Freq == target_freq, :);
        s.Abs_I_A   = abs(double(s.Current_Net_A));
        s.Torque_Nm = double(s.Torque_Net_Ncm) / 100.0;
        all_sub = [all_sub; s]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์: %s', stall_files{i});
    end
end

if isempty(all_sub)
    error('ไม่พบข้อมูล Motor_Freq == %g', target_freq);
end

[G, grp] = findgroups(all_sub(:, {'PWM_Percent'}));
grp.Mean_Torque_Nm = splitapply(@(x) mean(x, 'omitnan'), all_sub.Torque_Nm, G);
grp.Mean_Abs_I_A   = splitapply(@(x) mean(x, 'omitnan'), all_sub.Abs_I_A, G);
grp = sortrows(grp, 'PWM_Percent');

% ฟิตเส้นตรงและคำนวณ R^2
p_fit  = polyfit(grp.Mean_Torque_Nm, grp.Mean_Abs_I_A, 1);
y_pred = polyval(p_fit, grp.Mean_Torque_Nm);
r2_val = 1 - sum((grp.Mean_Abs_I_A - y_pred).^2) / max(sum((grp.Mean_Abs_I_A - mean(grp.Mean_Abs_I_A)).^2), eps);

slope     = p_fit(1);
intercept = p_fit(2);

tau_st_100  = mean(all_sub.Torque_Nm(all_sub.PWM_Percent == 100), 'omitnan');
i_at_tau_st = slope * tau_st_100 + intercept;

x_line = linspace(0, tau_st_100, 200);
y_line = slope * x_line + intercept;

fig = figure('Name', 'Current vs Torque @ 20000 Hz', 'Color', 'white');
ax  = axes('Parent', fig, 'Color', 'white', ...
    'XColor', 'black', 'YColor', 'black', 'LineWidth', 1.1, 'TickDir', 'out');
hold(ax, 'on'); box(ax, 'on');

% เส้นตรง Linear Fit แบบเส้นทึบสีแดง จบตรง tau_ST
plot(ax, x_line, y_line, '-', 'Color', [0.85 0.12 0.15], 'LineWidth', 2.5, ...
    'DisplayName', sprintf('Linear Fit: |i| = %.2f\\cdot\\tau + %.2f A (R^2 = %.4f)', slope, intercept, r2_val));

% เส้นประดิ่งและจุดมาร์กตำแหน่ง tau_ST
plot(ax, [tau_st_100, tau_st_100], [0, i_at_tau_st], '--', ...
    'Color', [0.2 0.2 0.2], 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(ax, tau_st_100, i_at_tau_st, 'o', 'Color', [0.55 0.0 0.0], ...
    'MarkerSize', 6, 'MarkerFaceColor', [0.55 0.0 0.0], 'HandleVisibility', 'off');

% จุดตัดบนแกน Current ที่ Torque = 0
plot(ax, 0, intercept, 'o', 'Color', [0.55 0.0 0.0], ...
    'MarkerSize', 1, 'MarkerFaceColor', [0.55 0.0 0.0], 'HandleVisibility', 'off');
text(ax, 0.004, intercept + 0.08, sprintf(' ', intercept), ...
    'Color', 'black', 'FontWeight', 'bold', 'VerticalAlignment', 'bottom');

xlim(ax, [0, 0.165]);
ylim(ax, [0, 5.5]);

% จัดเรียงสเกลแกน X แบบบรรทัดเดียวพร้อมแสดงค่าตัวเลข tau_ST
raw_x  = [0, 0.02, 0.04, 0.06, 0.08, 0.10, 0.12, tau_st_100];
raw_xl = {'0', '0.02', '0.04', '0.06', '0.08', '0.10', '0.12', sprintf('\\tau_{ST} = %.4f', tau_st_100)};
[x_sorted, x_idx] = sort(raw_x);
xticks(ax, x_sorted);
xticklabels(ax, raw_xl(x_idx));
ax.XAxis.MinorTick = 'on';
ax.XAxis.MinorTickValues = 0:0.01:0.165;

% สเกลแกน Y ละเอียดพร้อมขีดสเกลย่อย
yticks(ax, 0:0.5:5.5);
ax.YAxis.MinorTick = 'on';
ax.YAxis.MinorTickValues = 0:0.1:5.5;

xlabel(ax, 'Torque \tau (N\cdotm)', 'Color', 'black', 'FontSize', 11.5, 'FontWeight', 'bold');
ylabel(ax, 'Current (A)', 'Color', 'black', 'FontSize', 11.5, 'FontWeight', 'bold');
title(ax, 'Current vs Torque', 'Color', 'black', 'FontWeight', 'bold');

lgd = legend(ax, 'Location', 'southeast');
set(lgd, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black');

grid(ax, 'on');
grid(ax, 'minor');