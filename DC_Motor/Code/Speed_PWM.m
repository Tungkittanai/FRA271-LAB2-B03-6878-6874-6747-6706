%% PWM_Analysis_Both_Currents.m
% สร้างกราฟหัวข้อ 3 แยกหน้าชัดเจน:
% 1. Speed vs Duty Cycle (No-Load)
% 2. No-Load Current vs Duty Cycle
% 3. Stall Current vs Duty Cycle
% 4. Peak Efficiency vs Duty Cycle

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

v_in = 12.0;

nl_all = table();
for i = 1:numel(noload_files)
    if exist(noload_files{i}, 'file') == 2
        t = readtable(noload_files{i});
        t.Abs_Omega = abs(double(t.Omega_LPF));
        t.Abs_I_NL  = abs(double(t.Current_Net_A));
        nl_all = [nl_all; t]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ No-Load: %s', noload_files{i});
    end
end

st_all = table();
for i = 1:numel(stall_files)
    if exist(stall_files{i}, 'file') == 2
        t = readtable(stall_files{i});
        t.Abs_I_ST  = abs(double(t.Current_Net_A));
        t.Torque_Nm = double(t.Torque_Net_Ncm) / 100.0;
        st_all = [st_all; t]; %#ok<AGROW>
    else
        warning('ไม่พบไฟล์ Stall: %s', stall_files{i});
    end
end

if isempty(nl_all) || isempty(st_all)
    error('ไม่พบข้อมูล No-Load หรือ Stall กรุณาตรวจสอบโฟลเดอร์ทำงาน');
end

freqs = sort(unique(double(nl_all.Motor_Freq)));

grp_vars_nl = table(double(nl_all.Motor_Freq), double(nl_all.PWM_Percent), ...
    'VariableNames', {'Freq', 'PWM'});
[G_nl, grp_nl] = findgroups(grp_vars_nl);
grp_nl.Mean_Omega = splitapply(@(x) mean(x, 'omitnan'), nl_all.Abs_Omega, G_nl);
grp_nl.Mean_I_NL  = splitapply(@(x) mean(x, 'omitnan'), nl_all.Abs_I_NL, G_nl);

grp_vars_st = table(double(st_all.Motor_Freq), double(st_all.PWM_Percent), ...
    'VariableNames', {'Freq', 'PWM'});
[G_st, grp_st] = findgroups(grp_vars_st);
grp_st.Mean_Tau   = splitapply(@(x) mean(x, 'omitnan'), st_all.Torque_Nm, G_st);
grp_st.Mean_I_ST  = splitapply(@(x) mean(x, 'omitnan'), st_all.Abs_I_ST, G_st);

tbl = outerjoin(grp_nl(:, {'Freq','PWM','Mean_Omega','Mean_I_NL'}), ...
                grp_st(:, {'Freq','PWM','Mean_Tau','Mean_I_ST'}), ...
                'Keys', {'Freq','PWM'}, 'MergeKeys', true);

tbl.Eta_Max_Pct = zeros(height(tbl), 1);
for r = 1:height(tbl)
    tau_st = tbl.Mean_Tau(r);
    w_nl   = tbl.Mean_Omega(r);
    i_st   = tbl.Mean_I_ST(r);
    i_nl   = tbl.Mean_I_NL(r);
    v_eff  = v_in * (tbl.PWM(r) / 100.0);

    if tau_st > 1e-6 && w_nl > 0 && v_eff > 0
        tau_v = linspace(1e-6, tau_st, 300);
        p_out = -(w_nl / tau_st) .* (tau_v .^ 2) + w_nl .* tau_v;
        p_in  = ((i_st - i_nl) / tau_st) .* tau_v .* v_eff + i_nl .* v_eff;
        eta_v = (p_out ./ max(p_in, eps)) * 100.0;
        tbl.Eta_Max_Pct(r) = max(eta_v, [], 'omitnan');
    else
        tbl.Eta_Max_Pct(r) = 0;
    end
end

colors = lines(numel(freqs));

% หน้า 1: Speed vs Duty Cycle (No-Load)
fig1 = figure('Name', '1. Speed vs Duty Cycle (No-Load)', ...
    'Color', 'white', 'Position', [100, 100, 900, 620]);
ax1 = axes('Parent', fig1, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax1, 'on'); box(ax1, 'on');
for k = 1:numel(freqs)
    sub = sortrows(tbl(tbl.Freq == freqs(k), :), 'PWM');
    plot(ax1, sub.PWM, sub.Mean_Omega, '-o', 'Color', colors(k,:), 'LineWidth', 2.2, ...
        'MarkerSize', 6, 'MarkerFaceColor', colors(k,:), 'DisplayName', sprintf('%g Hz', freqs(k)));
end
xlim(ax1, [0, 100]); xticks(ax1, 0:10:100);
ax1.XAxis.MinorTick = 'on'; ax1.XAxis.MinorTickValues = 0:5:100; ax1.YAxis.MinorTick = 'on';
xlabel(ax1, 'PWM Duty Cycle (%)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax1, 'RPM', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax1, 'Speed vs Duty Cycle (No-Load)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);
lgd1 = legend(ax1, 'Location', 'northwest');
set(lgd1, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax1, 'on'); grid(ax1, 'minor');

% หน้า 2: No-Load Current vs Duty Cycle
fig2 = figure('Name', '2. No-Load Current vs Duty Cycle', ...
    'Color', 'white', 'Position', [130, 100, 900, 620]);
ax2 = axes('Parent', fig2, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax2, 'on'); box(ax2, 'on');
for k = 1:numel(freqs)
    sub = sortrows(tbl(tbl.Freq == freqs(k), :), 'PWM');
    plot(ax2, sub.PWM, sub.Mean_I_NL, '-s', 'Color', colors(k,:), 'LineWidth', 2.2, ...
        'MarkerSize', 6, 'MarkerFaceColor', colors(k,:), 'DisplayName', sprintf('%g Hz', freqs(k)));
end
xlim(ax2, [0, 100]); xticks(ax2, 0:10:100);
ax2.XAxis.MinorTick = 'on'; ax2.XAxis.MinorTickValues = 0:5:100; ax2.YAxis.MinorTick = 'on';
xlabel(ax2, 'PWM Duty Cycle (%)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax2, 'No-Load Current |i_{NL}| (A)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax2, 'No-Load Current vs Duty Cycle', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);
lgd2 = legend(ax2, 'Location', 'northwest');
set(lgd2, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax2, 'on'); grid(ax2, 'minor');

% หน้า 3: Stall Current vs Duty Cycle
fig3 = figure('Name', '3. Stall Current vs Duty Cycle', ...
    'Color', 'white', 'Position', [160, 100, 900, 620]);
ax3 = axes('Parent', fig3, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax3, 'on'); box(ax3, 'on');
for k = 1:numel(freqs)
    sub = sortrows(tbl(tbl.Freq == freqs(k), :), 'PWM');
    plot(ax3, sub.PWM, sub.Mean_I_ST, '-d', 'Color', colors(k,:), 'LineWidth', 2.2, ...
        'MarkerSize', 6, 'MarkerFaceColor', colors(k,:), 'DisplayName', sprintf('%g Hz', freqs(k)));
end
xlim(ax3, [0, 100]); xticks(ax3, 0:10:100);
ax3.XAxis.MinorTick = 'on'; ax3.XAxis.MinorTickValues = 0:5:100; ax3.YAxis.MinorTick = 'on';
xlabel(ax3, 'PWM Duty Cycle (%)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax3, 'Stall Current |i_{ST}| (A)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax3, 'Stall Current vs Duty Cycle', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);
lgd3 = legend(ax3, 'Location', 'northwest');
set(lgd3, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax3, 'on'); grid(ax3, 'minor');

% หน้า 4: Efficiency vs Duty Cycle
fig4 = figure('Name', '4. Efficiency vs Duty Cycle', ...
    'Color', 'white', 'Position', [190, 100, 900, 620]);
ax4 = axes('Parent', fig4, 'Color', 'white', 'XColor', 'black', 'YColor', 'black', ...
    'LineWidth', 1.1, 'TickDir', 'out');
hold(ax4, 'on'); box(ax4, 'on');
for k = 1:numel(freqs)
    sub = sortrows(tbl(tbl.Freq == freqs(k), :), 'PWM');
    plot(ax4, sub.PWM, sub.Eta_Max_Pct, '-^', 'Color', colors(k,:), 'LineWidth', 2.2, ...
        'MarkerSize', 6, 'MarkerFaceColor', colors(k,:), 'DisplayName', sprintf('%g Hz', freqs(k)));
end
xlim(ax4, [0, 100]); xticks(ax4, 0:10:100);
ax4.XAxis.MinorTick = 'on'; ax4.XAxis.MinorTickValues = 0:5:100; ax4.YAxis.MinorTick = 'on';
xlabel(ax4, 'PWM Duty Cycle (%)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
ylabel(ax4, 'Peak Efficiency \eta_{max} (%)', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 11);
title(ax4, 'Efficiency vs Duty Cycle', 'Color', 'black', 'FontWeight', 'bold', 'FontSize', 12.5);
lgd4 = legend(ax4, 'Location', 'southeast');
set(lgd4, 'Color', 'white', 'EdgeColor', 'black', 'TextColor', 'black', 'FontSize', 9.5);
grid(ax4, 'on'); 
grid(ax4, 'minor');