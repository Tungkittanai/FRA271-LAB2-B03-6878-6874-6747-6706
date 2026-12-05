%% CharCurves_MultiVoltage_20kHz.m
% สร้าง Motor Characteristic Curves ที่แรงดันต่างๆ (@ 20,000 Hz):
% 3.6V (PWM 30%), 6.0V (PWM 50%), 9.6V (PWM 80%), 12.0V (PWM 100%)
% แยกเป็น 4 Figure หน้าละ 1 กราฟ:
% 1. Speed vs Torque
% 2. Current vs Torque
% 3. Power vs Torque
% 4. Efficiency vs Torque

clear; clc; close all;

noload_files = { ...
    'NoLoad1_Display_20261125_002125.csv', ...
    'NoLoad2_Display_20261125_001229.csv', ...
    'NoLoad3_Display_20261125_003257.csv'  ...
};

stall_files = { ...
    'Stall1_Display_20261124_230813.csv', ...
    'Stall2_Display_20261124_231758.csv', ...
    'Stall3_Display_20261124_233749.csv'  ...
};

target_freq = 20000;
v_bus       = 12.0;
pwm_list    = [30, 50, 80, 100];
volt_list   = v_bus * (pwm_list / 100.0); % [3.6, 6.0, 9.6, 12.0] V

% --- 1. โหลดข้อมูล No-Load และ Stall เฉพาะ 20,000 Hz ---
nl_sub = table();
for i = 1:numel(noload_files)
    if exist(noload_files{i}, 'file') == 2
        t = readtable(noload_files{i});
        s = t(double(t.Motor_Freq) == target_freq, :);
        s.Abs_Omega = abs(double(s.Omega_LPF));
        s.Abs_I_NL  = abs(double(s.Current_Net_A));
        nl_sub = [nl_sub; s]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ No-Load: %s', noload_files{i});
    end
end

st_sub = table();
for i = 1:numel(stall_files)
    if exist(stall_files{i}, 'file') == 2
        t = readtable(stall_files{i});
        s = t(double(t.Motor_Freq) == target_freq, :);
        s.Abs_I_ST  = abs(double(s.Current_Net_A));
        s.Torque_Nm = double(s.Torque_Net_Ncm) / 100.0;
        st_sub = [st_sub; s]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ Stall: %s', stall_files{i});
    end
end

if isempty(nl_sub) || isempty(st_sub)
    error('ไม่พบข้อมูลที่ความถี่ %g Hz', target_freq);
end

% --- 2. คำนวณเส้น Characteristic สำหรับแต่ละระดับแรงดัน/PWM ---
n_cases = numel(pwm_list);
curves  = repmat(struct( ...
    'pwm', 0, 'volt', 0, 'label', '', ...
    'tau_st', 0, 'w_nl', 0, 'i_nl', 0, 'i_st', 0, ...
    'tau', [], 'speed', [], 'curr', [], 'power', [], 'eff', [] ...
), n_cases, 1);

for c = 1:n_cases
    p_val = pwm_list(c);
    v_val = volt_list(c);

    nl_p = nl_sub(double(nl_sub.PWM_Percent) == p_val, :);
    st_p = st_sub(double(st_sub.PWM_Percent) == p_val, :);

    w_nl   = mean(nl_p.Abs_Omega, 'omitnan');
    i_nl   = mean(nl_p.Abs_I_NL,  'omitnan');
    tau_st = mean(st_p.Torque_Nm, 'omitnan');
    i_st   = mean(st_p.Abs_I_ST,  'omitnan');

    if isnan(w_nl),   w_nl = 0;   end
    if isnan(i_nl),   i_nl = 0;   end
    if isnan(tau_st), tau_st = 0; end
    if isnan(i_st),   i_st = 0;   end

    tau_v   = linspace(1e-6, max(tau_st, 1e-5), 400);
    if tau_st > 1e-6 && w_nl > 0
        speed_v = w_nl * (1.0 - tau_v / tau_st);
    else
        speed_v = zeros(size(tau_v));
    end

    if tau_st > 1e-6
        curr_v = i_nl + ((i_st - i_nl) / tau_st) * tau_v;
    else
        curr_v = i_nl * ones(size(tau_v));
    end

    power_v = tau_v .* speed_v;
    if v_val > 0
        p_in_v = curr_v * v_val;
        eff_v  = (power_v ./ max(p_in_v, eps)) * 100.0;
    else
        eff_v = zeros(size(tau_v));
    end

    curves(c).pwm   = p_val;
    curves(c).volt  = v_val;
    curves(c).label = sprintf('%.1f V (PWM %g%%)', v_val, p_val);
    curves(c).tau_st = tau_st;
    curves(c).w_nl   = w_nl;
    curves(c).i_nl   = i_nl;
    curves(c).i_st   = i_st;
    curves(c).tau    = tau_v;
    curves(c).speed  = speed_v;
    curves(c).curr   = curr_v;
    curves(c).power  = power_v;
    curves(c).eff    = eff_v;
end

% สีเรียงจาก 3.6V -> 6.0V -> 9.6V -> 12.0V
colors = [ ...
    0.15 0.45 0.75; ... % 3.6 V (ฟ้า)
    0.18 0.62 0.28; ... % 6.0 V (เขียว)
    0.90 0.55 0.10; ... % 9.6 V (ส้ม)
    0.82 0.14 0.16  ... % 12.0 V (แดง)
];

max_tau_plot = 0.16;

% =========================================================================
% หน้า 1: Speed vs Torque ที่แรงดันต่างๆ
% =========================================================================
fig1 = figure('Name', '1. Speed vs Torque (Multi-Voltage)', ...
    'Color', 'white', 'Position', [80, 80, 920, 620]);
ax1 = axes('Parent', fig1, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax1, 'on'); box(ax1, 'on');

for c = 1:n_cases
    plot(ax1, curves(c).tau, curves(c).speed, '-', 'Color', colors(c,:), ...
        'LineWidth', 2.4, 'DisplayName', curves(c).label);
    if curves(c).tau_st > 0
        plot(ax1, curves(c).tau_st, 0, 'o', 'Color', colors(c,:), ...
            'MarkerSize', 6, 'MarkerFaceColor', colors(c,:), 'HandleVisibility', 'off');
    end
end

xlim(ax1, [0, max_tau_plot]);
xticks(ax1, 0:0.02:max_tau_plot);
ax1.XAxis.MinorTick = 'on'; ax1.XAxis.MinorTickValues = 0:0.01:max_tau_plot;
ax1.YAxis.MinorTick = 'on';

xlabel(ax1, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax1, 'Speed (RPM)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax1, 'Speed vs Torque ( Different Voltages @ 20,000 Hz )', ...
    'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);

lgd1 = legend(ax1, 'Location', 'northeast');
set(lgd1, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax1, 'on'); grid(ax1, 'minor');

% =========================================================================
% หน้า 2: Current vs Torque ที่แรงดันต่างๆ
% =========================================================================
fig2 = figure('Name', '2. Current vs Torque (Multi-Voltage)', ...
    'Color', 'white', 'Position', [115, 100, 920, 620]);
ax2 = axes('Parent', fig2, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax2, 'on'); box(ax2, 'on');

for c = 1:n_cases
    plot(ax2, curves(c).tau, curves(c).curr, '-', 'Color', colors(c,:), ...
        'LineWidth', 2.4, 'DisplayName', curves(c).label);
    if curves(c).tau_st > 0
        plot(ax2, curves(c).tau_st, curves(c).curr(end), 'o', 'Color', colors(c,:), ...
            'MarkerSize', 6, 'MarkerFaceColor', colors(c,:), 'HandleVisibility', 'off');
    end
end

xlim(ax2, [0, max_tau_plot]);
xticks(ax2, 0:0.02:max_tau_plot);
ax2.XAxis.MinorTick = 'on'; ax2.XAxis.MinorTickValues = 0:0.01:max_tau_plot;
ax2.YAxis.MinorTick = 'on';

xlabel(ax2, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax2, 'Current (A)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax2, 'Current vs Torque ( Different Voltages @ 20,000 Hz )', ...
    'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);

lgd2 = legend(ax2, 'Location', 'northwest');
set(lgd2, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax2, 'on'); grid(ax2, 'minor');

% =========================================================================
% หน้า 3: Power vs Torque ที่แรงดันต่างๆ
% =========================================================================
fig3 = figure('Name', '3. Power vs Torque (Multi-Voltage)', ...
    'Color', 'white', 'Position', [150, 120, 920, 620]);
ax3 = axes('Parent', fig3, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax3, 'on'); box(ax3, 'on');

for c = 1:n_cases
    plot(ax3, curves(c).tau, curves(c).power, '-', 'Color', colors(c,:), ...
        'LineWidth', 2.4, 'DisplayName', curves(c).label);
end

xlim(ax3, [0, max_tau_plot]);
xticks(ax3, 0:0.02:max_tau_plot);
ax3.XAxis.MinorTick = 'on'; ax3.XAxis.MinorTickValues = 0:0.01:max_tau_plot;
ax3.YAxis.MinorTick = 'on';

xlabel(ax3, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax3, 'Power P_{out} (\tau_L\cdot\omega)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax3, 'Power vs Torque ( Different Voltages @ 20,000 Hz )', ...
    'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);

lgd3 = legend(ax3, 'Location', 'northeast');
set(lgd3, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax3, 'on'); grid(ax3, 'minor');

% =========================================================================
% หน้า 4: Efficiency vs Torque ที่แรงดันต่างๆ
% =========================================================================
fig4 = figure('Name', '4. Efficiency vs Torque (Multi-Voltage)', ...
    'Color', 'white', 'Position', [185, 140, 920, 620]);
ax4 = axes('Parent', fig4, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax4, 'on'); box(ax4, 'on');

for c = 1:n_cases
    plot(ax4, curves(c).tau, curves(c).eff, '-', 'Color', colors(c,:), ...
        'LineWidth', 2.4, 'DisplayName', curves(c).label);
end

xlim(ax4, [0, max_tau_plot]);
xticks(ax4, 0:0.02:max_tau_plot);
ax4.XAxis.MinorTick = 'on'; ax4.XAxis.MinorTickValues = 0:0.01:max_tau_plot;
ax4.YAxis.MinorTick = 'on';

xlabel(ax4, 'Torque \tau_L (N\cdotm)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax4, 'Efficiency \eta (%)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax4, 'Efficiency vs Torque ( Different Voltages @ 20,000 Hz )', ...
    'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);

lgd4 = legend(ax4, 'Location', 'northeast');
set(lgd4, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax4, 'on'); grid(ax4, 'minor');