clc; clear; close all;

%% 1. ตั้งค่าโฟลเดอร์ การกรอง และช่วงข้อมูล
folderPath        = pwd;          % โฟลเดอร์หลัก (เก็บไฟล์ปกติ และ/หรือไฟล์ R...)
reverseFolderPath = '';           % ระบุ path แยกหากไฟล์ R... อยู่คนละโฟลเดอร์
targetSignalName  = 'Current(AVG)'; % ค้นหาชื่อสัญญาณนี้ก่อน; หากไม่เจอจะใช้ signalIndex
signalIndex       = 2;            % ตำแหน่งสัญญาณสำรอง (1 หรือ 2)
removeZeros       = true;         % ตัดค่า 0 ออกก่อนคำนวณค่าเฉลี่ยของแต่ละจุดกระแส
removeOutliers    = false;        % ตั้งเป็น true หากต้องการตัดจุดที่หลุดจากแนวเส้นตรงออก
reverseSign       = -1;           % ไฟล์ที่มี R นำหน้า (เช่น R1_1.0A.mat) จะเป็นกระแส -1.0A

% การแบ่งช่วงให้ละเอียดขึ้น:
% 'manual' = แนะนำให้ใช้ เพื่อคุมขอบเขตแต่ละช่วงและจุด 0A ได้ละเอียดตรงจุด
% 'auto'   = ตรวจจับจุดเปลี่ยนความชันอัตโนมัติ (เพิ่ม numSegments ให้มากขึ้นได้)
segmentMode  = 'manual';
numSegments  = 8;
segmentEdges = [-5.0, -3.5, -2.0, -0.5, 0.0, 0.5, 1.5, 2.7, 3.8, 4.8, 5.0];

% โซนกันชนรอบจุด 0A (กันค่าแกว่งตอนกระแสเป็น 0A ไม่ให้เพี้ยน)
zeroDeadbandA = 0.05;

% ชื่อไฟล์ฟังก์ชันที่จะสร้างอัตโนมัติ
funcFileName = 'calcCurrentFromAVG.m';

%% 2. รวบรวมไฟล์จากโฟลเดอร์ที่ระบุ
fileEntries = struct('fullpath', {}, 'name', {}, 'forceReverse', {});

mainFiles = dir(fullfile(folderPath, '*.mat'));
for i = 1:numel(mainFiles)
    if ~mainFiles(i).isdir
        fileEntries(end+1) = struct( ... %#ok<AGROW>
            'fullpath', fullfile(folderPath, mainFiles(i).name), ...
            'name', mainFiles(i).name, ...
            'forceReverse', false);
    end
end

if ~isempty(reverseFolderPath) && exist(reverseFolderPath, 'dir')
    revFiles = dir(fullfile(reverseFolderPath, '*.mat'));
    for i = 1:numel(revFiles)
        if ~revFiles(i).isdir
            fileEntries(end+1) = struct( ... %#ok<AGROW>
                'fullpath', fullfile(reverseFolderPath, revFiles(i).name), ...
                'name', revFiles(i).name, ...
                'forceReverse', true);
        end
    end
end

if isempty(fileEntries)
    error('ไม่พบไฟล์ .mat ในโฟลเดอร์ที่ระบุ');
end

%% 3. อ่านข้อมูลและเฉลี่ยตามแต่ละค่า Current (ทั้งทิศปกติและกลับทิศ)
rawList = [];
sigLabel = sprintf('Signal #%d', signalIndex);
resolvedSigIdx = [];

for i = 1:numel(fileEntries)
    fname = fileEntries(i).name;
    tokens = regexp(fname, '^(R?)(\d+)_([0-9]+(?:\.[0-9]+)?)A\.mat$', 'tokens', 'once');
    if isempty(tokens), continue; end
    
    isRev  = ~isempty(tokens{1}) || fileEntries(i).forceReverse;
    magVal = str2double(tokens{3});
    
    if isRev && magVal > 0
        currVal = round(reverseSign * magVal, 4);
    else
        currVal = round(magVal, 4);
    end
    
    S = load(fileEntries(i).fullpath);
    if ~isfield(S, 'data'), continue; end
    
    nSig = numel(S.data);
    if isempty(resolvedSigIdx) && nSig > 0
        for cIdx = 1:nSig
            try
                candName = strtrim(char(S.data{cIdx}.Name));
                cleanCand = regexprep(lower(candName), '[^a-z0-9]', '');
                cleanTarget = regexprep(lower(targetSignalName), '[^a-z0-9]', '');
                if strcmp(cleanCand, cleanTarget) || contains(cleanCand, 'currentavg')
                    resolvedSigIdx = cIdx;
                    break;
                end
            catch
            end
        end
        if isempty(resolvedSigIdx)
            resolvedSigIdx = min(signalIndex, nSig);
        end
    end
    
    if ~isempty(resolvedSigIdx) && nSig >= resolvedSigIdx
        try
            tmpName = strtrim(char(S.data{resolvedSigIdx}.Name));
            if ~isempty(tmpName)
                sigLabel = tmpName;
            end
        catch
        end
        
        vals = double(S.data{resolvedSigIdx}.Values.Data(:));
        vals = vals(~isnan(vals));
        if removeZeros
            vals = vals(vals ~= 0);
        end
        
        if ~isempty(vals)
            rawList = [rawList; struct('current', currVal, 'vals', vals, 'isRev', isRev)]; %#ok<AGROW>
        end
    end
end

if isempty(rawList)
    error('ไม่มีข้อมูลที่ใช้งานได้หลังการกรอง หรือชื่อไฟล์ไม่ตรงรูปแบบ');
end

allCurrents = sort(unique([rawList.current]));
meanVals = zeros(size(allCurrents));
for k = 1:numel(allCurrents)
    idx = ([rawList.current] == allCurrents(k));
    meanVals(k) = mean(vertcat(rawList(idx).vals));
end

if removeOutliers && numel(allCurrents) >= 5
    pInit = polyfit(allCurrents, meanVals, 1);
    resInit = abs(meanVals - polyval(pInit, allCurrents));
    madVal = median(resInit);
    if madVal == 0, madVal = std(resInit); end
    keepMask = resInit <= max(5 * madVal, 1e-6);
else
    keepMask = true(size(allCurrents));
end

xData = allCurrents(keepMask);
yData = meanVals(keepMask);

fprintf('\nพบจุดกระแสทั้งหมด %d ระดับ (ตั้งแต่ %.2f A ถึง %.2f A) | สัญญาณ: %s\n', ...
        numel(xData), min(xData), max(xData), sigLabel);

%% 4. กำหนดขอบเขตช่วง (Edges)
if strcmpi(segmentMode, 'auto')
    maxChanges = max(0, min(numSegments - 1, numel(xData) - 3));
    if maxChanges > 0
        cpIdx = findchangepts(yData, 'Statistic', 'linear', 'MaxNumChanges', maxChanges);
        cpIdx = sort(unique(cpIdx(:)'));
        edges = [xData(1), xData(cpIdx), xData(end)];
    else
        edges = [xData(1), xData(end)];
    end
else
    edges = sort(unique(segmentEdges(:)'));
    edges(1) = min(edges(1), xData(1));
    edges(end) = max(edges(end), xData(end));
end

nSegs = numel(edges) - 1;

%% 5. พล็อตกราฟละเอียด + คำนวณสมการ R2 และ RMSE รายช่วง
figure('Name', [sigLabel ' - Detailed Piecewise Linear Fit'], 'Color', 'w', 'Position', [100, 100, 1220, 760]);
hold on; grid on; box on;

plot(allCurrents, meanVals, 'o', 'Color', [0.65 0.65 0.65], 'MarkerSize', 5, ...
     'DisplayName', 'All Mean Points (After Zero Filter)');
plot(xData, yData, '-o', 'Color', [0.2 0.2 0.2], 'LineWidth', 1.2, ...
     'MarkerSize', 4.5, 'MarkerFaceColor', [0.15 0.55 0.95], ...
     'DisplayName', 'Plotted Mean Points');

if min(xData) < 0 && max(xData) > 0
    xline(0, '--', 'Color', [0.8 0.8 0.8], 'LineWidth', 1.2, 'DisplayName', '0 A Boundary');
end

segColors = lines(max(nSegs, 1));
xMinAll = min(xData);
xMaxAll = max(xData);
xSpanAll = max(xMaxAll - xMinAll, 1);

yMinAll = min(yData);
yMaxAll = max(yData);
ySpanAll = max(yMaxAll - yMinAll, 1);

xlim([xMinAll - 0.04*xSpanAll, xMaxAll + 0.04*xSpanAll]);
ylim([yMinAll - 0.06*ySpanAll, yMaxAll + (0.06 + 0.045*nSegs)*ySpanAll]);
axLimX = xlim;
axLimY = ylim;

segModels = struct('segID', {}, 'xStart', {}, 'xEnd', {}, 'nPts', {}, ...
                   'm', {}, 'c', {}, 'r2', {}, 'rmse', {}, 'yAtStart', {}, 'yAtEnd', {});

fprintf('\n=== รายละเอียดสมการและการแบ่งช่วงแบบละเอียด ===\n');
for s = 1:nSegs
    xStart = edges(s);
    xEnd   = edges(s+1);
    
    if s < nSegs
        mask = (xData >= xStart) & (xData < xEnd);
    else
        mask = (xData >= xStart) & (xData <= xEnd);
    end
    
    xSeg = xData(mask);
    ySeg = yData(mask);
    
    if numel(xSeg) >= 2
        p = polyfit(xSeg, ySeg, 1);
        yPred = polyval(p, xSeg);
        rmseVal = sqrt(mean((ySeg - yPred).^2));
        ssRes = sum((ySeg - yPred).^2);
        ssTot = sum((ySeg - mean(ySeg)).^2);
        if ssTot > 0
            r2Val = 1 - (ssRes / ssTot);
        else
            r2Val = 1;
        end
        
        xStartLine = min(xSeg);
        if s < nSegs
            xEndLine = edges(s+1);
        else
            xEndLine = max(xSeg);
        end
        
        xLine = linspace(xStartLine, xEndLine, 50);
        yLine = polyval(p, xLine);
        
        plot(xLine, yLine, '-', 'Color', segColors(s,:), 'LineWidth', 2.5, ...
             'DisplayName', sprintf('Seg %d [%.2f–%.2f A]', s, xStartLine, xEndLine));
        
        signStr = '+'; if p(2) < 0, signStr = '-'; end
        eqStr = sprintf('Seg %d [%.2f–%.2fA] (n=%d): y = %.4fx %s %.4f | R2=%.4f, RMSE=%.2f', ...
                        s, xStartLine, xEndLine, numel(xSeg), p(1), signStr, abs(p(2)), r2Val, rmseVal);
        
        xBox = axLimX(1) + 0.015 * (axLimX(2) - axLimX(1));
        yBox = axLimY(2) - (0.03 + (s - 1) * 0.042) * (axLimY(2) - axLimY(1));
        
        text(xBox, yBox, eqStr, ...
             'Color', [0.05 0.05 0.05], ...
             'EdgeColor', segColors(s,:), ...
             'LineWidth', 1.3, ...
             'FontWeight', 'bold', ...
             'FontSize', 8.5, ...
             'BackgroundColor', [1 1 1 0.95], ...
             'Margin', 2.5);
        
        fprintf('Seg %2d [%6.2f – %6.2f A] | n=%2d | y = %11.6f*x %s %11.6f | R2 = %.5f | RMSE = %.4f\n', ...
                s, xStartLine, xEndLine, numel(xSeg), p(1), signStr, abs(p(2)), r2Val, rmseVal);
        
        segModels(end+1) = struct( ... %#ok<SAGROW>
            'segID', numel(segModels) + 1, ...
            'xStart', xStartLine, ...
            'xEnd', xEndLine, ...
            'nPts', numel(xSeg), ...
            'm', p(1), ...
            'c', p(2), ...
            'r2', r2Val, ...
            'rmse', rmseVal, ...
            'yAtStart', polyval(p, xStartLine), ...
            'yAtEnd', polyval(p, xEndLine));
    else
        fprintf('Seg %2d [%6.2f – %6.2f A] | ข้ามช่วงนี้เพราะมีจุดข้อมูลน้อยกว่า 2 จุด (n=%d)\n', ...
                s, xStart, xEnd, numel(xSeg));
    end
end

xlabel('Current (A)', 'FontSize', 12, 'FontWeight', 'bold', 'Color', [0.1 0.1 0.1]);
ylabel([sigLabel ' (Mean)'], 'FontSize', 12, 'FontWeight', 'bold', 'Color', [0.1 0.1 0.1]);
title(['Detailed Piecewise Linear Fit of ' sigLabel], 'FontSize', 13, 'FontWeight', 'bold', 'Color', [0.1 0.1 0.1]);
set(gca, 'XColor', [0.15 0.15 0.15], 'YColor', [0.15 0.15 0.15]);
legend('Location', 'southeast');
hold off;

%% 6. สร้างโค้ด MATLAB Function (เรียง threshold จากน้อยไปมาก + กันชนรอบ 0A)
if isempty(segModels)
    warning('ไม่มีช่วงใดที่มีจุดข้อมูล >= 2 จุด จึงไม่ได้สร้างโค้ดฟังก์ชัน');
    return;
end

nM = numel(segModels);

yZeroEst = [];
for idxM = 1:nM
    sm = segModels(idxM);
    if sm.xStart <= 0 && sm.xEnd >= 0
        yZeroEst(end+1) = sm.c; %#ok<AGROW>
    end
end
if isempty(yZeroEst)
    [~, nearIdx] = min(abs(xData));
    yZeroRef = yData(nearIdx);
    slopeZeroRef = segModels(1).m;
else
    yZeroRef = mean(yZeroEst);
    slopeZeroRef = segModels(1).m;
    for idxM = 1:nM
        if segModels(idxM).xStart <= 0 && segModels(idxM).xEnd >= 0
            slopeZeroRef = segModels(idxM).m;
            break;
        end
    end
end

yBandHalf = abs(slopeZeroRef) * zeroDeadbandA;
yZeroLow  = yZeroRef - yBandHalf;
yZeroHigh = yZeroRef + yBandHalf;

splitList = [];
for idxM = 1:(nM - 1)
    ySp = 0.5 * (segModels(idxM).yAtEnd + segModels(idxM + 1).yAtStart);
    splitList = [splitList; struct('ySplit', ySp, 'modelIdx', idxM)]; %#ok<AGROW>
end

if ~isempty(splitList)
    [~, ord] = sort([splitList.ySplit], 'ascend');
    splitList = splitList(ord);
end

[~, baseFuncName, ~] = fileparts(funcFileName);

% --- 6A: ไฟล์ .m สำหรับใช้งานใน MATLAB ทั่วไป ---
linesFile = {};
linesFile{end+1} = sprintf('function currentA = %s(analogVal)', baseFuncName);
linesFile{end+1} = '% แปลงค่าสัญญาณ Current(AVG) (y) เป็นกระแสไฟฟ้า Current (A) (x) แบบแบ่งช่วงละเอียด';
linesFile{end+1} = sprintf('%% มีโซนกันชนรอบ 0A ที่ y = %.6f (+/- %.6f, เทียบเท่า +/- %.4f A)', yZeroRef, yBandHalf, zeroDeadbandA);

for idxM = 1:nM
    sm = segModels(idxM);
    sgChar = '+'; if sm.c < 0, sgChar = '-'; end
    linesFile{end+1} = sprintf('%%   Seg %2d [%6.2f - %6.2f A] (n=%2d, R2=%.4f, RMSE=%.2f): y = %.6f*x %s %.6f', ...
                               sm.segID, sm.xStart, sm.xEnd, sm.nPts, sm.r2, sm.rmse, sm.m, sgChar, abs(sm.c));
end

linesFile{end+1} = '';
linesFile{end+1} = 'currentA = zeros(size(analogVal));';
linesFile{end+1} = 'for k = 1:numel(analogVal)';
linesFile{end+1} = '    y = analogVal(k);';
if zeroDeadbandA > 0
    linesFile{end+1} = sprintf('    if y >= %.6f && y <= %.6f', yZeroLow, yZeroHigh);
    linesFile{end+1} = '        currentA(k) = 0;';
    for idxS = 1:numel(splitList)
        sp = splitList(idxS);
        sm = segModels(sp.modelIdx);
        linesFile{end+1} = sprintf('    elseif y < %.6f', sp.ySplit);
        linesFile{end+1} = sprintf('        currentA(k) = (y - (%.6f)) / (%.6f);', sm.c, sm.m);
    end
    lastSm = segModels(nM);
    linesFile{end+1} = '    else';
    linesFile{end+1} = sprintf('        currentA(k) = (y - (%.6f)) / (%.6f);', lastSm.c, lastSm.m);
    linesFile{end+1} = '    end';
else
    for idxS = 1:numel(splitList)
        sp = splitList(idxS);
        sm = segModels(sp.modelIdx);
        if idxS == 1
            linesFile{end+1} = sprintf('    if y < %.6f', sp.ySplit);
        else
            linesFile{end+1} = sprintf('    elseif y < %.6f', sp.ySplit);
        end
        linesFile{end+1} = sprintf('        currentA(k) = (y - (%.6f)) / (%.6f);', sm.c, sm.m);
    end
    lastSm = segModels(nM);
    linesFile{end+1} = '    else';
    linesFile{end+1} = sprintf('        currentA(k) = (y - (%.6f)) / (%.6f);', lastSm.c, lastSm.m);
    linesFile{end+1} = '    end';
end
linesFile{end+1} = 'end';
linesFile{end+1} = 'end';

funcCodeText = strjoin(linesFile, '\n');

fid = fopen(fullfile(folderPath, funcFileName), 'w');
fprintf(fid, '%s\n', funcCodeText);
fclose(fid);

% --- 6B: โค้ดพร้อมก๊อปวางใน Simulink MATLAB Function Block โดยตรง ---
linesSimulink = {};
linesSimulink{end+1} = 'function currentA = fcn(analogVal)';
linesSimulink{end+1} = '% พร้อมก๊อปปี้ไปวางใน Simulink MATLAB Function Block โดยตรง (แบ่งช่วงละเอียด)';
linesSimulink{end+1} = 'y = double(analogVal(1));';

if zeroDeadbandA > 0
    linesSimulink{end+1} = sprintf('if y >= %.6f && y <= %.6f', yZeroLow, yZeroHigh);
    linesSimulink{end+1} = '    currentA = 0;';
    for idxS = 1:numel(splitList)
        sp = splitList(idxS);
        sm = segModels(sp.modelIdx);
        linesSimulink{end+1} = sprintf('elseif y < %.6f', sp.ySplit);
        linesSimulink{end+1} = sprintf('    currentA = (y - (%.6f)) / (%.6f);', sm.c, sm.m);
    end
    lastSm = segModels(nM);
    linesSimulink{end+1} = 'else';
    linesSimulink{end+1} = sprintf('    currentA = (y - (%.6f)) / (%.6f);', lastSm.c, lastSm.m);
    linesSimulink{end+1} = 'end';
else
    for idxS = 1:numel(splitList)
        sp = splitList(idxS);
        sm = segModels(sp.modelIdx);
        if idxS == 1
            linesSimulink{end+1} = sprintf('if y < %.6f', sp.ySplit);
        else
            linesSimulink{end+1} = sprintf('elseif y < %.6f', sp.ySplit);
        end
        linesSimulink{end+1} = sprintf('    currentA = (y - (%.6f)) / (%.6f);', sm.c, sm.m);
    end
    lastSm = segModels(nM);
    linesSimulink{end+1} = 'else';
    linesSimulink{end+1} = sprintf('    currentA = (y - (%.6f)) / (%.6f);', lastSm.c, lastSm.m);
    linesSimulink{end+1} = 'end';
end
linesSimulink{end+1} = 'end';

simulinkCodeText = strjoin(linesSimulink, '\n');

fprintf('\n====================================================================\n');
fprintf('1) โค้ดสำหรับบันทึกเป็นไฟล์ %s (เรียกใช้ใน MATLAB ได้ทันที)\n', funcFileName);
fprintf('====================================================================\n');
fprintf('%s\n', funcCodeText);

fprintf('\n====================================================================\n');
fprintf('2) โค้ดพร้อมก๊อปปี้ไปวางใน Simulink MATLAB Function Block โดยตรง\n');
fprintf('====================================================================\n');
fprintf('%s\n', simulinkCodeText);
fprintf('====================================================================\n');