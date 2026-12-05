%% Plot_Combined_Characteristics_20kHz_ExactAlign.m
% พล็อตรวม Speed, Current, Power (Out) และ Efficiency vs. Torque (N*m) @ 20,000 Hz, PWM 100% (12V)
% ทุกเส้นโค้งใช้กรอบพล็อตความกว้างเดียวกัน จึงตรงกับแกน Torque ทุกจุด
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
    end
end

tau_st = mean(st_tau_nm, 'omitnan');
i_st   = mean(st_curr_a, 'omitnan');
w_nl   = mean(nl_omega, 'omitnan');
i_nl   = mean(nl_curr_a, 'omitnan');

tau_vals   = linspace(1e-6, tau_st, 500);
speed_vals = w_nl * (1 - tau_vals / tau_st);
curr_vals  = i_nl + ((i_st - i_nl) / tau_st) * tau_vals;
power_vals = tau_vals .* speed_vals;
p_in_vals  = curr_vals * v_in;
eff_vals   = (power_vals ./ p_in_vals) * 100.0;

fig = figure('Name', 'Complete Motor Characteristics (Exact Align)', ...
    'Color', 'white', 'Position', [80, 80, 1150, 700]);

base_pos = [0.075, 0.14, 0.535, 0.74];

% 1. แกนหลักซ้าย: Speed vs Torque
ax1 = axes('Parent', fig, 'Units', 'normalized', 'Position', base_pos, ...
    'Color', 'white', 'XColor', 'black', 'YColor', 'black', 'LineWidth', 1.1, 'TickDir', 'out');
hold(ax1, 'on'); box(ax1, 'off');
h_spd = plot(ax1, tau_vals, speed_vals, '-', 'Color', [0.07 0.29 0.47], 'LineWidth', 2.4);
xlim(ax1, [0, 0.16]);
ylim(ax1, [0, 260]);

raw_x  = [0, 0.02, 0.04, 0.06, 0.08, 0.10, 0.12, tau_st, 0.16];
raw_xl = { ...
    '0', '0.02', '0.04', '0.06', '0.08', '0.10', '0.12', ...
    sprintf('\\tau_{ST} = %.4f', tau_st), '0.16' ...
};
[x_sorted, x_idx] = sort(raw_x);
xticks(ax1, x_sorted);
xticklabels(ax1, raw_xl(x_idx));
ax1.XAxis.MinorTick = 'on';
ax1.XAxis.MinorTickValues = 0:0.01:0.16;

yticks(ax1, 0:25:250);
ax1.YAxis.MinorTick = 'on';
ax1.YAxis.MinorTickValues = 0:5:260;

xlabel(ax1, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax1, 'Speed (RPM)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 10.5);

% 2. แกนขวาที่ 1 (ติดขอบขวาของกรอบกราฟ): Current (ใช้ Position เดียวกับ ax1)
ax2 = axes('Parent', fig, 'Units', 'normalized', 'Position', base_pos, ...
    'Color', 'none', 'XColor', 'none', 'YColor', 'black', ...
    'YAxisLocation', 'right', 'LineWidth', 1.1, 'TickDir', 'out');
hold(ax2, 'on'); box(ax2, 'off');
h_cur = plot(ax2, tau_vals, curr_vals, '-', 'Color', [0.84 0.15 0.16], 'LineWidth', 2.4);
xlim(ax2, [0, 0.16]);
ylim(ax2, [0, 5.0]);
yticks(ax2, 0:0.5:5.0);
ax2.YAxis.MinorTick = 'on';
ax2.YAxis.MinorTickValues = 0:0.1:5.0;
ylabel(ax2, 'Current (A)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 10.5);

% 3. กรอบพล็อตสำหรับ Power และ Efficiency (คงขนาดและ xlim เท่ากับ ax1 เป๊ะ เพื่อไม่ให้เส้นเบี้ยว)
ax3 = axes('Parent', fig, 'Units', 'normalized', 'Position', base_pos, ...
    'Color', 'none', 'XColor', 'none', 'YColor', 'none', 'LineWidth', 1.1);
hold(ax3, 'on'); box(ax3, 'off');
h_pwr = plot(ax3, tau_vals, power_vals, '-', 'Color', [0.29 0.29 0.29], 'LineWidth', 2.4);
xlim(ax3, [0, 0.16]);
ylim(ax3, [0, 10.0]);

ax4 = axes('Parent', fig, 'Units', 'normalized', 'Position', base_pos, ...
    'Color', 'none', 'XColor', 'none', 'YColor', 'none', 'LineWidth', 1.1);
hold(ax4, 'on'); box(ax4, 'off');
h_eff = plot(ax4, tau_vals, eff_vals, '-', 'Color', [0.12 0.43 0.18], 'LineWidth', 2.4);
xlim(ax4, [0, 0.16]);
ylim(ax4, [0, 45.0]);

% 4. แถบสเกลแยกด้านขวาสำหรับ Power (แถวที่ 2) และ Efficiency (แถวที่ 3)
sc3 = axes('Parent', fig, 'Units', 'normalized', ...
    'Position', [0.685, 0.14, 0.001, 0.74], ...
    'Color', 'none', 'XColor', 'none', 'YColor', 'black', ...
    'YAxisLocation', 'right', 'LineWidth', 1.1, 'TickDir', 'out');
ylim(sc3, [0, 10.0]);
yticks(sc3, 0:1:10);
sc3.YAxis.MinorTick = 'on';
sc3.YAxis.MinorTickValues = 0:0.2:10;
ylabel(sc3, 'Power P_{out} (\tau_L\cdot\omega)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 10.5);

sc4 = axes('Parent', fig, 'Units', 'normalized', ...
    'Position', [0.765, 0.14, 0.001, 0.74], ...
    'Color', 'none', 'XColor', 'none', 'YColor', 'black', ...
    'YAxisLocation', 'right', 'LineWidth', 1.1, 'TickDir', 'out');
ylim(sc4, [0, 45.0]);
yticks(sc4, 0:5:45);
sc4.YAxis.MinorTick = 'on';
sc4.YAxis.MinorTickValues = 0:1:45;
ylabel(sc4, 'Efficiency \eta (%)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 10.5);

grid(ax1, 'on');
grid(ax1, 'minor');

title(ax1, 'Complete DC Motor Performance Characteristics @ 20,000 Hz, PWM 100% (12V)', ...
    'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12);

lgd = legend(ax1, [h_spd, h_cur, h_pwr, h_eff], ...
    {'Speed', 'Current', 'Power (Out)', 'Efficiency'}, ...
    'Location', 'northoutside', 'Orientation', 'horizontal');
set(lgd, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black');