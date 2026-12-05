%% FRA271 Lab 2.3 BLDC - plot all result graphs (MATLAB)
% Data = 3 samples per level (Motor Pilot screenshots and oscilloscope images)
% Run this file; PNGs (200 dpi) are saved to ./MATLAB_Figures
clear; clc; close all;
outdir = fullfile(fileparts(mfilename('fullpath')), 'MATLAB_Figures');
if ~exist(outdir, 'dir'), mkdir(outdir); end
p = 7;                                   % pole pairs of A2212 13T
lv = {'+1542','+3582','+6078','-1542','-3582','-6012'};

% ---- per-level data ----
ref    = [1542 3582 6078 -1542 -3582 -6012];          % Speed Reference (rpm)
mpMean = [1512 3351 5964 -1482 -3476 -5620];      % Motor Pilot mean (rpm)
mpSD   = [18 140 201.6 24 48.9 125];
fMean  = [175.83 409.13 700.33 175.77 401.8 671.53];       % BEMF electrical frequency (Hz)
fSD    = [1.91 14.78 3.94 2.57 7.73 13];
lag12  = [128 120.67 119 251 240 240.33];  lag12SD = [15.72 4.04 1 10.39 1 0.58];   % CH1->CH2 (deg)
lag13  = [241.33 240 242.67 127.67 120.67 123.33];  lag13SD = [10.21 1 0.58 12.74 0.58 0.58];   % CH1->CH3 (deg)
% frequency of the 3 oscilloscope samples per level, in capture order (Hz)
fimg = cell(1,6);
fimg{1} = [174.4 175.1 178];
fimg{2} = [392.3 420 415.1];
fimg{3} = [696 701.3 703.7];
fimg{4} = [172.8 177.4 177.1];
fimg{5} = [393.5 403.1 408.8];
fimg{6} = [657.7 673.4 683.5];
% zero-crossing position inside 60 deg floating segment (deg)
zcFall = [29.1 27.5 31.2 33.0 21.5 27.5 19.9];
zcRise = [18.2 28.3 9.7 15.1 10.9 22.0];

sgn    = sign(ref);
fS     = sgn .* fMean;                   % signed frequency
nCalc  = 60 * fS / p;                    % speed from frequency (rpm)
nCalcSD = 60 * fSD / p;
kFit   = sum(fS .* mpMean) / sum(fS.^2); % LS fit through origin (rpm/Hz)
fprintf('Fit slope = %.3f rpm/Hz (theory %.3f), p = %.2f\n', kFit, 60/p, 60/kFit);
fprintf('Error calc vs MP (%%): '); fprintf('%.1f  ', (abs(nCalc)-abs(mpMean))./abs(mpMean)*100); fprintf('\n');

cB = [0.18 0.43 0.71]; cO = [0.88 0.54 0.12]; cG = [0.23 0.60 0.29]; cM = [0.71 0.22 0.62]; cR = [0.70 0.13 0.13];
save_fig = @(h, name) exportgraphics(h, fullfile(outdir, [name '.png']), 'Resolution', 200);

%% Fig 1: speed vs BEMF frequency
h = figure('Color','w','Position',[100 100 760 470]); hold on; grid on; box on;
ff = linspace(-760, 760, 2);
plot(ff, 60*ff/p, '-', 'Color', [0.6 0.65 0.7], 'LineWidth', 1.6);
plot(ff, kFit*ff, '--', 'Color', cO, 'LineWidth', 1.4);
plot(fS, ref, 'x', 'Color', cR, 'MarkerSize', 11, 'LineWidth', 2);
errorbar(fS, mpMean, mpSD, mpSD, fSD, fSD, 'o', 'Color', cB, 'MarkerFaceColor', cB, 'MarkerSize', 6, 'LineWidth', 1.2);
xline(0,'k-'); yline(0,'k-');
for i = 1:6
    text(fS(i) + 25*sgn(i), mpMean(i) - 450*sgn(i), sprintf('%+d', mpMean(i)), 'Color', cB, 'FontSize', 9, 'HorizontalAlignment', 'center');
end
xlabel('Electrical frequency of BEMF, f (Hz)   (negative = reverse direction)');
ylabel('Mechanical speed (rpm)');
legend({sprintf('Theory: n = 60f/7  (%.3f rpm/Hz)', 60/p), sprintf('Linear fit of measured data (%.3f rpm/Hz)', kFit), ...
        'Speed reference', 'Motor Pilot speed (mean \pm SD)'}, 'Location', 'northwest');
xlim([-800 800]); ylim([-7000 7000]);
save_fig(h, 'fig_speed_vs_freq');

%% Fig 2: speed vs capture order
h = figure('Color','w','Position',[100 100 900 380]);
tl = tiledlayout(1, 2, 'TileSpacing', 'compact');
cols = {cB, cO, cG}; ttl = {'Forward', 'Reverse'};
for s = 1:2
    nexttile; hold on; grid on; box on;
    for j = 1:3
        i = (s-1)*3 + j; n = 60*fimg{i}/p;
        plot(1:numel(n), n, 'o-', 'Color', cols{j}, 'MarkerFaceColor', cols{j}, 'MarkerSize', 4, 'LineWidth', 1.2, ...
             'DisplayName', ['Ref ' lv{i}]);
        yline(abs(ref(i)), ':', 'Color', cols{j}, 'LineWidth', 1.2, 'HandleVisibility', 'off');
    end
    title(ttl{s}); xlabel('Sample no. (capture order)'); ylabel('|n| = 60f/7 (rpm)');
    xlim([0.5 3.5]); xticks(1:3); ylim([1000 6500]); legend('Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 8);
end
save_fig(h, 'fig_speed_time');

%% Fig 3: speed comparison bars
h = figure('Color','w','Position',[100 100 800 380]); hold on; box on; grid on;
Y = [abs(ref); abs(mpMean); abs(nCalc)]';
b = bar(Y, 'grouped', 'BarWidth', 0.85);
b(1).FaceColor = [0.73 0.73 0.73]; b(2).FaceColor = cB; b(3).FaceColor = cO;
errorbar(b(2).XEndPoints, Y(:,2), mpSD, 'k.', 'LineWidth', 1, 'CapSize', 5);
errorbar(b(3).XEndPoints, Y(:,3), nCalcSD, 'k.', 'LineWidth', 1, 'CapSize', 5);
set(gca, 'XTick', 1:6, 'XTickLabel', lv);
xlabel('Speed Reference (rpm)'); ylabel('|Speed| (rpm)'); ylim([0 8000]);
legend({'Speed Reference', 'Motor Pilot (mean \pm SD)', '60f/7 from oscilloscope (mean \pm SD)'}, 'Location', 'north', 'Orientation', 'horizontal');
save_fig(h, 'fig_speed_compare');

%% Fig 4: phase shift
h = figure('Color','w','Position',[100 100 800 370]); hold on; box on; grid on;
x = 1:6;
errorbar(x - 0.08, lag12, lag12SD, 'o', 'Color', cB, 'MarkerFaceColor', cB, 'LineWidth', 1.2, 'CapSize', 6);
errorbar(x + 0.08, lag13, lag13SD, 's', 'Color', cM, 'MarkerFaceColor', cM, 'LineWidth', 1.2, 'CapSize', 6);
yline(120, '--', '120\circ', 'Color', [0.5 0.5 0.5], 'LabelHorizontalAlignment', 'right');
yline(240, '--', '240\circ', 'Color', [0.5 0.5 0.5], 'LabelHorizontalAlignment', 'right');
xline(3.5, 'k-');
text(2, 275, 'Forward: CH1 \rightarrow CH2 \rightarrow CH3', 'HorizontalAlignment', 'center');
text(5, 275, 'Reverse: CH1 \rightarrow CH3 \rightarrow CH2', 'HorizontalAlignment', 'center');
set(gca, 'XTick', x, 'XTickLabel', lv); xlim([0.5 6.5]); ylim([90 290]);
xlabel('Speed Reference (rpm)'); ylabel('Phase shift (\circ)');
legend({'CH1 \rightarrow CH2', 'CH1 \rightarrow CH3'}, 'Location', 'west');
save_fig(h, 'fig_phase_bar');

%% Fig 5: zero-crossing positions
h = figure('Color','w','Position',[100 100 720 300]); hold on; box on;
patch([0 60 60 0], [-0.5 -0.5 1.6 1.6], [0.93 0.93 0.93], 'EdgeColor', 'none');
xline(30, 'k--', 'theory 30\circ', 'LabelVerticalAlignment', 'top', 'LabelOrientation', 'horizontal');
scatter(zcFall, ones(size(zcFall)), 40, cB, 'filled');
scatter(zcRise, zeros(size(zcRise)), 40, cO, 'filled');
errorbar(mean(zcFall), 1.25, std(zcFall), 'horizontal', 'd', 'Color', cB, 'MarkerFaceColor', cB, 'LineWidth', 1.2);
errorbar(mean(zcRise), 0.25, std(zcRise), 'horizontal', 'd', 'Color', cO, 'MarkerFaceColor', cO, 'LineWidth', 1.2);
text(59, -0.35, 'commutation at 60\circ', 'HorizontalAlignment', 'right', 'FontSize', 9);
set(gca, 'YTick', [0 1], 'YTickLabel', {'Rising (A)', 'Falling (C)'}, 'Layer', 'top');
xlim([0 60]); ylim([-0.5 1.6]);
xlabel('ZC position after start of floating segment (electrical \circ)');
fprintf('ZC falling %.1f +- %.1f, rising %.1f +- %.1f deg\n', mean(zcFall), std(zcFall), mean(zcRise), std(zcRise));
save_fig(h, 'fig_zc_positions');

disp(['Saved figures to ' outdir]);
