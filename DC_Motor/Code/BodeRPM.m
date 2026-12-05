%% BodeRPM.m - Complete Script (Supports .csv & .mat | Time + FFT + Bode [fc = 15 Hz, Phase 0 to -90 deg])

%% 1. ตั้งค่าไฟล์และจุดตัดความถี่
matFile   = "NoLoad2_Display_20261125_001229.csv";

inIdx     = 4;       % ใช้เมื่อเป็นไฟล์ .mat (4: Motor Angular Velocity / Raw)
outIdx    = 5;       % ใช้เมื่อเป็นไฟล์ .mat (5: LP_RPM / Filtered)
fsCsvHz   = 100;     % ความถี่สุ่ม/อัปเดตสำหรับไฟล์ .csv หากไม่มีคอลัมน์เวลา (ปรับได้ตามต้องการ)
tStart    = 2;       % เวลาเริ่มต้น (s)
tEnd      = 12;      % เวลาสิ้นสุด (s)

fcHz      = 15;      % จุดตัดความถี่ตามที่กำหนด (15 Hz)

%% 2. โหลดข้อมูลและเตรียมแกนเวลา / Fs (รองรับทั้ง .csv และ .mat)
if ~isfile(matFile)
    error("ไม่พบไฟล์: %s (ตรวจสอบโฟลเดอร์ปัจจุบันหรือพาธไฟล์)", matFile);
end

[~, ~, fileExt] = fileparts(matFile);

if strcmpi(fileExt, ".csv")
    tbl = readtable(matFile);
    varNames = string(tbl.Properties.VariableNames);

    if contains("Time", varNames, 'IgnoreCase', true)
        tCol = varNames(find(strcmpi(varNames, "Time"), 1));
        tRaw = double(tbl.(tCol)(:));
    else
        tRaw = (0:(height(tbl) - 1))' * (1 / fsCsvHz);
    end

    if contains("Omega_Raw", varNames, 'IgnoreCase', true)
        inCol = varNames(find(strcmpi(varNames, "Omega_Raw"), 1));
        inRaw = double(tbl.(inCol)(:));
    else
        inRaw = double(tbl{:, min(inIdx, width(tbl))});
    end

    if contains("Omega_LPF", varNames, 'IgnoreCase', true)
        outCol = varNames(find(strcmpi(varNames, "Omega_LPF"), 1));
        outRaw = double(tbl.(outCol)(:));
    else
        outRaw = inRaw;
    end

    outSync = interp1(tRaw, outRaw, tRaw, 'linear', 'extrap');
else
    s  = load(matFile);
    ds = s.data;

    tsIn  = ds.getElement(inIdx).Values;
    tsOut = ds.getElement(outIdx).Values;

    tRaw  = double(tsIn.Time(:));
    inRaw = double(tsIn.Data(:));

    tOutRaw = double(tsOut.Time(:));
    outRaw  = double(tsOut.Data(:));

    outSync = interp1(tOutRaw, outRaw, tRaw, 'linear', 'extrap');
end

% เลือกช่วงเวลาที่ต้องการ (หากช่วง [tStart, tEnd] ไม่มีข้อมูลในไฟล์สั้น ให้ใช้ข้อมูลทั้งหมดแทน)
winMask = (tRaw >= tStart) & (tRaw <= tEnd);
if nnz(winMask) < 4
    tWin   = tRaw;
    inWin  = inRaw;
    outWin = outSync;
    tStartPlot = tWin(1);
    tEndPlot   = tWin(end);
else
    tWin   = tRaw(winMask);
    inWin  = inRaw(winMask);
    outWin = outSync(winMask);
    tStartPlot = tStart;
    tEndPlot   = tEnd;
end

dtWin = median(diff(tWin));
if isempty(dtWin) || dtWin <= 0 || isnan(dtWin)
    dtWin = 1 / fsCsvHz;
end
FsWin = 1 / dtWin;
nyqHz = FsWin / 2;

tUni   = (tWin(1):dtWin:tWin(end))';
inUni  = interp1(tWin, inWin,  tUni, 'linear', 'extrap');
outUni = interp1(tWin, outWin, tUni, 'linear', 'extrap');

%% 3. คำนวณ FFT (AC) และ Bode Response (fc = 15 Hz)
[fAxis, magIn]  = computeSingleSidedFft(inUni  - mean(inUni),  FsWin);
[~,     magOut] = computeSingleSidedFft(outUni - mean(outUni), FsWin);

fBode     = logspace(-0.3, log10(max(nyqHz, 100)), 1000);
magBode   = -10 .* log10(1 + (fBode ./ fcHz).^2);        % ลดลง -3 dB ที่ fc และ -20 dB/decade
phaseBode = -rad2deg(atan(fBode ./ fcHz));               % วิ่งจาก 0 ลงไป -90 deg (-45 deg ที่ fc)

%% 4. พล็อตกราฟ (พื้นหลังสีขาว ตัวอักษรและเส้นแกนสีดำ)
[~, baseName, ~] = fileparts(matFile);
cleanBaseName    = strrep(baseName, '_', '\_');

% --- รูปที่ 1: Time Domain + FFT Comparison ---
figure('Name', 'Time Domain & FFT Comparison', 'NumberTitle', 'off', ...
    'Color', 'w', 'Position', [80 80 1200 720]);

ax1 = subplot(2, 1, 1);
plot(ax1, tWin, inWin,  'Color', [0.50 0.50 0.50], 'LineWidth', 1.0, ...
    'DisplayName', 'Before Low-Pass (Input)');
hold(ax1, 'on');
plot(ax1, tWin, outWin, 'Color', [0.00 0.25 1.00], 'LineWidth', 1.4, ...
    'DisplayName', 'After Low-Pass (Output)');
xlim(ax1, [tStartPlot, max(tEndPlot, tStartPlot + eps)]);
xlabel(ax1, 'Time (s)');
ylabel(ax1, 'Speed (RPM)');
title(ax1, sprintf('Time Domain (%g-%g s) | %s | Motor Angular Velocity vs LP\_RPM', ...
    tStartPlot, tEndPlot, cleanBaseName));
legend(ax1, 'show', 'Location', 'southeast', 'TextColor', 'k', 'Color', 'w');

ax2 = subplot(2, 1, 2);
plot(ax2, fAxis, magIn,  'Color', [0.50 0.50 0.50], 'LineWidth', 1.0, ...
    'DisplayName', 'Before LP');
hold(ax2, 'on');
plot(ax2, fAxis, magOut, 'Color', [0.00 0.25 1.00], 'LineWidth', 1.3, ...
    'DisplayName', 'After LP');

yl2 = ylim(ax2);
if fcHz <= nyqHz
    xline(ax2, fcHz, '--r', 'LineWidth', 1.3, ...
        'DisplayName', sprintf('Cutoff (%.0f Hz)', fcHz));
end
ylim(ax2, yl2);
xlim(ax2, [0, min(80, nyqHz)]);
xlabel(ax2, 'Frequency (Hz)');
ylabel(ax2, 'Magnitude');
title(ax2, sprintf('FFT Spectrum Comparison (Cutoff = %.0f Hz)', fcHz));
legend(ax2, 'show', 'Location', 'northeast', 'TextColor', 'k', 'Color', 'w');

styleLightAxes([ax1, ax2]);

% --- รูปที่ 2: Bode Plot (Magnitude dB + Phase 0 to -90 deg, fc = 15 Hz) ---
figure('Name', 'Bode Plot (fc = 15 Hz)', 'NumberTitle', 'off', ...
    'Color', 'w', 'Position', [140 120 1100 720]);

axBodeMag = subplot(2, 1, 1);
semilogx(axBodeMag, fBode, magBode, 'Color', [0.00 0.45 0.85], 'LineWidth', 1.6);
hold(axBodeMag, 'on');
xline(axBodeMag, fcHz, '--r', 'LineWidth', 1.2);
xlim(axBodeMag, [0.5, max(fBode)]);
ylabel(axBodeMag, 'Magnitude (dB)');
title(axBodeMag, sprintf('Bode Plot of Low-Pass Filter (f_c = %.0f Hz)', fcHz));

axBodePhase = subplot(2, 1, 2);
semilogx(axBodePhase, fBode, phaseBode, 'Color', [0.00 0.45 0.85], 'LineWidth', 1.6);
hold(axBodePhase, 'on');
xline(axBodePhase, fcHz, '--r', 'LineWidth', 1.2);
ylim(axBodePhase, [-90, 0]);
yticks(axBodePhase, [-90 -60 -30 0]);
xlim(axBodePhase, [0.5, max(fBode)]);
xlabel(axBodePhase, 'Frequency (Hz)');
ylabel(axBodePhase, 'Phase (deg)');

styleLightAxes([axBodeMag, axBodePhase]);

%% Helper Functions
function [fVec, magVec] = computeSingleSidedFft(sigVec, fsHz)
    nPts   = numel(sigVec);
    win    = hann(nPts);
    gain   = 2 / sum(win);
    fftOut = fft(sigVec(:) .* win, nPts);
    nHalf  = floor(nPts / 2) + 1;
    fVec   = (0:(nHalf - 1))' * (fsHz / nPts);
    magVec = abs(fftOut(1:nHalf)) * gain;
end

function styleLightAxes(axList)
    set(axList, ...
        'Color', 'w', ...
        'XColor', 'k', ...
        'YColor', 'k', ...
        'GridColor', [0.75 0.75 0.75], ...
        'MinorGridColor', [0.88 0.88 0.88], ...
        'LineWidth', 0.9);
    grid(axList, 'on');
    for k = 1:numel(axList)
        axList(k).XLabel.Color = 'k';
        axList(k).YLabel.Color = 'k';
        axList(k).Title.Color  = 'k';
    end
end