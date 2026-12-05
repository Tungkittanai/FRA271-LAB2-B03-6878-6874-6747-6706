function R = stepper_serial(k, t_prof, f_prof, name, dirv)
%STEPPER_SERIAL  One Stepper test on MotorXplorer, talking to the board
%  directly over the ST-Link serial port (same packet as MotorXploer.slx:
%  Tx = '%' + [PWM Motorfreq Stepfreq](single) + [M0 M1 M2 DIR EN](int16) + 'N'
%  Rx = '%' + [vel load cur pwm_echo f_echo](single) + 'N').
%   k      : microstep divisor 1,2,4,8,16,32
%   t_prof : time points [s] of the STEP-frequency profile (from 0)
%   f_prof : STEP frequency [Hz] at those points (linear between points)
%   name   : saved as data\<name>.mat
%   dirv   : direction 0/1 (default 0)
% Driver is enabled only while the profile runs (+0.5 s before/after).
if nargin < 5, dirv = 0; end
root = 'C:\FRA271_LAB2_Stepper';
cli  = '"C:\Program Files\STMicroelectronics\STM32Cube\STM32CubeProgrammer\bin\STM32_Programmer_CLI.exe"';
N    = 200;
tab  = [1 0 0 0; 2 1 0 0; 4 0 1 0; 8 1 1 0; 16 0 0 1; 32 1 0 1];
ms   = tab(tab(:,1)==k, 2:4);
pkt  = @(f,en) [uint8(37) typecast(single([0 5000 f]),'uint8') typecast(int16([ms dirv en]),'uint8') uint8(78)];
t_prof = t_prof(:)'; f_prof = f_prof(:)'; T = t_prof(end);

s = serialport('COM3', 2000000);
cleanup = onCleanup(@() local_stop(s, pkt));
pause(0.3);
[~,~] = system([cli ' -c port=SWD mode=HOTPLUG -rst']);   % align RX buffer
pause(0.5); flush(s);

buf = uint8([]); D = zeros(200000, 6); nD = 0;
t0 = tic; tl = -1;
while true
tt = toc(t0) - 0.5;
if tt > T + 0.5, break; end
if tt < 0 || tt > T, f = 0; en = 1; else, f = interp1(t_prof, f_prof, tt); en = 0; end
if tt - tl >= 0.005, write(s, pkt(f, en), 'uint8'); tl = tt; end
n = s.NumBytesAvailable;
if n > 0
buf = [buf read(s, n, 'uint8')]; %#ok<AGROW>
h = find(buf(1:end-21) == 37 & buf(22:end) == 78);
if ~isempty(h)
h = h([true diff(h) >= 22]);
for j = h
nD = nD + 1;
D(nD,:) = [tt double(typecast(buf(j+1:j+20), 'single'))];
end
buf = buf(h(end)+22:end);
end
end
end
D = D(1:nD, :);
R.name = name; R.k = k; R.N = N; R.dir = dirv; R.when = datetime('now');
R.t_prof = t_prof; R.f_prof = f_prof;
R.t = D(:,1); R.w = D(:,2); R.load = D(:,3); R.cur = D(:,4);
R.pwm_echo = D(:,5); R.fe = D(:,6);
R.w_cmd = 2*pi*R.fe/(N*k);
save(fullfile(root, 'data', [name '.mat']), 'R');
fprintf('%s  k=%d  %d samples  mean|w| last 20%%=%.2f rad/s\n', name, k, nD, mean(abs(R.w(R.t > 0.8*T & R.t < T))));
end

function local_stop(s, pkt)
for i = 1:30, write(s, pkt(0, 1), 'uint8'); pause(0.005); end
end
