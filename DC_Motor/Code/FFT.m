%% FFTonlyRPM.m - Complete Script (Pick .mat/.csv File | FFT Only, Raw Signal Only, No Cutoff [White BG, Black Labels])
clear; clc; close all;

%% 1. เลือกไฟล์และตั้งค่าพารามิเตอร์
[file_name, file_path] = uigetfile({'*.mat;*.csv', 'Data Files (*.mat, *.csv)'; '*.mat', 'MAT Files (*.mat)'; '*.csv', 'CSV Files (*.csv)'}, ...
    'เลือกไฟล์ข้อมูลมอเตอร์ (.mat หรือ .csv)');
if isequal(file_name, 0)
    disp('ยกเลิกการเลือกไฟล์');
    return;
end

matFile = fullfile(file_path, file_name);
[~, baseName, fileExt] = fileparts(matFile);

inIdx   = 4;       % 4: Motor Angular Velocity (Raw) [สำหรับไฟล์ .mat]
outIdx  = 5;       % 5: LP_RPM (Filtered) [สำหรับไฟล์ .mat]
fsCsvHz = 100;     % ความถี่สุ่ม/อัปเดตสำหรับไฟล์ .csv หากไม่มีคอลัมน์เวลา
tStart  = 2;       % เวลาเริ่มต้น (s)
tEnd    = 12;      % เวลาสิ้นสุด (s)

%% 2. โหลดข้อมูลและเตรียมแกนเวลา / Fs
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

winMask = (tRaw >= tStart) & (tRaw <= tEnd);
if nnz(winMask) < 4
    tWin       = tRaw;
    inWin      = inRaw;
    outWin     = outSync;
    tStartPlot = tWin(1);
    tEndPlot   = tWin(end);
else
    tWin       = tRaw(winMask);
    inWin      = inRaw(winMask);
    outWin     = outSync(winMask);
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

%% 3. คำนวณ FFT (AC)
[fAxis, magIn] = computeSingleSidedFft(inUni - mean(inUni), FsWin);

%% 4. พล็อตกราฟ (พื้นหลังสีขาว ตัวอักษรและเส้นแกนสีดำ)
cleanBaseName = strrep(baseName, '_', '\_');

% --- รูปที่ 1: FFT Only (Raw) ---
figure('Name', ['FFT - ' file_name], 'NumberTitle', 'off', ...
    'Color', 'w', 'Position', [80 80 1200 480]);

ax2 = axes;
plot(ax2, fAxis, magIn, 'Color', [0.00 0.25 1.00], 'LineWidth', 1.3, ...
    'DisplayName', 'Raw RPM FFT');

xlim(ax2, [0, min(80, nyqHz)]);
xlabel(ax2, 'Frequency (Hz)', 'Color', 'k');
ylabel(ax2, 'Magnitude', 'Color', 'k');
title(ax2, sprintf('FFT Spectrum (%s)', cleanBaseName), 'Color', 'k');
legend(ax2, 'show', 'Location', 'northeast', 'TextColor', 'k', 'Color', 'w');

styleLightAxes(ax2);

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