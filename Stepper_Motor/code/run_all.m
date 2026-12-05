% run_all.m - Lab 2.2 Stepper: run every experiment and save raw data
% Resumable: runs whose .mat already exists in data\ are skipped.
K   = [1 2 4 8 16 32];
REP = 3;
D   = 'C:\FRA271_LAB2_Stepper\data';
done = @(n) isfile(fullfile(D,[n '.mat']));
lg = fopen(fullfile(D,'run_log.txt'),'a');
note = @(s) fprintf(lg,'%s  %s\n',string(datetime('now')),s);

%% EXP 1a - staircase (5 steps/s) to see step size, 1 rep per mode
for k = K
n = sprintf('E1a_k%d',k);
if ~done(n), stepper_serial(k,[0 6],[5 5],n); note(n); end
end
%% EXP 1b - same speed 60 rpm in every mode (ripple / smoothness)
for r = 1:REP
for k = K
f = 60*200*k/60; n = sprintf('E1b_k%d_r%d',k,r);
if ~done(n), stepper_serial(k,[0 1 7],[0 f f],n); note(n); end
end
end
%% EXP 2 - frequency vs speed, staircase 30..300 rpm, 3 s per level
rpm = [30 60 120 180 240 300];
for r = 1:REP
for k = K
f = rpm*200*k/60;
t = []; ff = []; tc = 0;
for j = 1:numel(f)
fp = 0; if j > 1, fp = f(j-1); end
t  = [t  tc+0.001*(j>1) tc+0.5 tc+3]; %#ok<AGROW>
ff = [ff fp f(j) f(j)];  %#ok<AGROW>
tc = tc + 3;
end
n = sprintf('E2_k%d_r%d',k,r);
if ~done(n), stepper_serial(k,t,ff,n); note(n); end
end
end
%% EXP 3 - start without ramp (pull-in), modes 1,2,16
lv = [150 225 300 375 450 525 600 675 750 900 1050];
for r = 1:REP
for k = [1 2 16]
for v = lv
f = v*200*k/60; n = sprintf('E3_k%d_rpm%d_r%d',k,v,r);
if ~done(n), stepper_serial(k,[0 2],[f f],n); note(n); end
end
end
end
%% EXP 4 - linear acceleration ramp 0 -> 2000 rpm, modes 1,2,16
acc = [100 200 500 1000 2000 5000];
for r = 1:REP
for k = [1 2 16]
for a = acc
T = 2000/a; fmax = 2000*200*k/60; n = sprintf('E4_k%d_a%d_r%d',k,a,r);
if ~done(n), stepper_serial(k,[0 T],[0 fmax],n); note(n); end
end
end
end
fclose(lg);
disp('ALL EXPERIMENTS DONE');
