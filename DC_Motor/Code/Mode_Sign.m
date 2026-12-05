%% 1. โหลดไฟล์และดึง Dataset
matFile = "Mode_Sign-magnitude1.mat";
s = load(matFile);
ds = s.data;

% เลือกลำดับสัญญาณ:
% 4: Motor Angular Velocity (หน่วยเป็น RPM อยู่แล้ว)
% 5: PWM Range (echo) -> แปลงเป็น V ด้วย (PWM / 65535) * 12
% กระแสในไฟล์: 2 = Current (PA1), 6 = Current(Load-Pass), 7 = Current(Calcu)
rpmIdx  = 4;
pwmIdx  = 5;
currIdx = 7; % เปลี่ยนเป็น 2 หรือ 7 ได้ถ้าต้องการเทียบตัวอื่น

tsRpm  = ds.getElement(rpmIdx).Values;
tsPwm  = ds.getElement(pwmIdx).Values;
tsCurr = ds.getElement(currIdx).Values;

tRpm   = tsRpm.Time(:);
rpmVal = double(tsRpm.Data(:));

tPwm    = tsPwm.Time(:);
pwmVal  = double(tsPwm.Data(:));
pwmVolt = (pwmVal ./ 65535) .* 12;

tCurr   = tsCurr.Time(:);
currVal = double(tsCurr.Data(:));

%% 2. จัดแกนเวลาให้ตรงกันและตัดข้อมูล 2 วินาทีแรกออก
tCommon     = tRpm;
pwmVoltSync = interp1(tPwm,  pwmVolt, tCommon, 'linear', 'extrap');
currSync    = interp1(tCurr, currVal, tCommon, 'linear', 'extrap');

trimSec = 2; % จำนวนวินาทีแรกที่ต้องการตัดออก
keepIdx = tCommon >= (tCommon(1) + trimSec);

tPlot    = tCommon(keepIdx);
rpmPlot  = rpmVal(keepIdx);
pwmPlot  = pwmVoltSync(keepIdx);
currPlot = currSync(keepIdx);

%% 3. พล็อตเปรียบเทียบ 3 ชั้น (พื้นหลังสีขาว ตัวหนังสือและแกนสีดำ)
figure('Name', 'Sign-Magnitude: Speed, PWM and Current', 'NumberTitle', 'off', 'Color', 'w');

ax1 = subplot(3,1,1);
plot(ax1, tPlot, rpmPlot, 'LineWidth', 1.2);
ylabel(ax1, 'Speed (RPM)');
title(ax1, 'Motor Speed, PWM and Current at Sign-magnitude Mode');

ax2 = subplot(3,1,2);
plot(ax2, tPlot, pwmPlot, 'LineWidth', 1.2);
ylabel(ax2, 'PWM (V)');

ax3 = subplot(3,1,3);
plot(ax3, tPlot, currPlot, 'LineWidth', 1.2);
ylabel(ax3, 'Current (A)');
xlabel(ax3, 'Time (s)');

allAx = [ax1, ax2, ax3];
set(allAx, ...
    'Color', 'w', ...
    'XColor', 'k', ...
    'YColor', 'k', ...
    'GridColor', [0.7 0.7 0.7], ...
    'MinorGridColor', [0.85 0.85 0.85], ...
    'LineWidth', 0.9);

grid(allAx, 'on');

for k = 1:numel(allAx)
    allAx(k).XLabel.Color = 'k';
    allAx(k).YLabel.Color = 'k';
    allAx(k).Title.Color  = 'k';
end