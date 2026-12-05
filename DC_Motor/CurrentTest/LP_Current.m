%% สคริปต์สำเร็จ: เทียบ Current (PA1) ก่อน-หลัง Low-Pass (แก้ DC ตก) + Bode Comparison
clear; clc; close all;

[files, path_name] = uigetfile('*.mat', ...
    'เลือกไฟล์ข้อมูล Current (PA1)', 'MultiSelect', 'on');
if isequal(files, 0)
    disp('ยกเลิกการเลือกไฟล์');
    return;
end
if ischar(files)
    files = {files};
end

% ตั้งค่าสเปก Low-Pass Filter (ปรับได้ตามต้องการ)
Fp    = 5;      % Passband frequency (Hz)
Fst   = 45;     % Stopband frequency (Hz)
Ap    = 1;      % Passband ripple (dB)
Ast   = 40;     % Stopband attenuation (dB)
t_cut = 2.0;    % ตัดช่วงเริ่มต้นออก (วินาที)

for k = 1:numel(files)
    fname = files{k};
    S = load(fullfile(path_name, fname));
    sigs = extract_all_signals(S);
    if isempty(sigs)
        warning('ไม่พบสัญญาณในไฟล์ %s', fname);
        continue;
    end

    % เลือกสัญญาณ Current (PA1) อัตโนมัติเป็นค่าเริ่มต้นถ้ามี
    default_idx = 1;
    for i = 1:numel(sigs)
        low_name = lower(sigs(i).name);
        if contains(low_name, 'pa1') || contains(low_name, 'curr') || contains(low_name, 'current')
            default_idx = i;
            break;
        end
    end

    if numel(sigs) == 1
        idx = 1;
    else
        [idx, ok] = listdlg('PromptString', ['เลือกสัญญาณ Current (PA1) ในไฟล์ ' fname ':'], ...
            'SelectionMode', 'single', 'ListString', {sigs.label}, 'InitialValue', default_idx);
        if ~ok, continue; end
    end

    sig = sigs(idx);
    t0 = max([t_cut, sig.t(1)]);
    t1 = sig.t(end);
    dt = median(diff(sig.t(sig.t >= t0)));
    Fs = 1 / dt;

    t_u = (t0:dt:t1)';
    x_raw = interp1(sig.t, sig.x, t_u, 'linear', 'extrap');

    % ออกแบบฟิลเตอร์และปรับ DC Gain ให้เป็น 1.0 พอดี เพื่อไม่ให้ระดับค่าตกลง
    try
        d_lp = designfilt('lowpassfir', ...
            'PassbandFrequency', Fp, ...
            'StopbandFrequency', Fst, ...
            'PassbandRipple', Ap, ...
            'StopbandAttenuation', Ast, ...
            'SampleRate', Fs);
        b = d_lp.Coefficients;
        a = 1;
    catch
        Wn = min(0.5 * (Fp + Fst) / (Fs/2), 0.99);
        [b, a] = butter(4, Wn, 'low');
    end

    if isscalar(a) && a == 1
        b = b / sum(b);
    else
        gain_dc = sum(b) / sum(a);
        b = b / gain_dc;
    end

    x_lp = filtfilt(b, a, x_raw);

    % ลบ DC เฉพาะตอนทำ FFT และ Empirical Bode
    u = x_raw - mean(x_raw);
    y = x_lp  - mean(x_lp);

    N = numel(t_u);
    half_N = floor(N / 2);
    f = (0:half_N)' * (Fs / N);

    U = fft(u);
    Y = fft(y);

    mag_u = abs(U(1:half_N+1)) / (N / 2);
    mag_y = abs(Y(1:half_N+1)) / (N / 2);
    if numel(f) > 2
        mag_u(2:end-1) = 2 * mag_u(2:end-1);
        mag_y(2:end-1) = 2 * mag_y(2:end-1);
    end

    % Empirical Bode Magnitude
    f_pos = f(2:end);
    eps_u = max(abs(U(1:half_N+1))) * 1e-6 + 1e-12;
    H_emp = Y(1:half_N+1) ./ (U(1:half_N+1) + eps_u);
    mag_db = 20 * log10(max(abs(H_emp), 1e-6));

    % Theoretical Reference Magnitude
    [h_ref, ~] = freqz(b, a, f_pos, Fs);
    mag_ref_db = 20 * log10(max(abs(h_ref), 1e-6));

    % พิมพ์สรุปค่าใน Command Window
    [~, i50]  = min(abs(f - 50));
    [~, i100] = min(abs(f - 100));
    fprintf('=== %s | %s (Fs = %.0f Hz) ===\n', fname, sig.name, Fs);
    fprintf('  Mean: %.2f -> %.2f\n', mean(x_raw), mean(x_lp));
    fprintf('  Std : %.4f -> %.4f\n', std(x_raw), std(x_lp));
    fprintf('  @50 Hz : %.4f -> %.4f | @100 Hz: %.4f -> %.4f\n', ...
        mag_u(i50), mag_y(i50), mag_u(i100), mag_y(i100));

    % พล็อตกราฟเปรียบเทียบ
    figure('Name', ['Current LP Ready - ' fname], 'Color', 'w', ...
        'Position', [70+30*k, 60+30*k, 1280, 740]);

    subplot(2,2,1);
    plot(t_u, x_raw, 'LineWidth', 1.0); hold on;
    plot(t_u, x_lp,  'LineWidth', 1.6); hold off;
    grid on;
    legend('Raw (ดิบ)', 'Low-Pass', 'Location', 'best');
    title(sprintf('Time Domain (%.1f-%.1f s) | Mean: %.1f->%.1f | Std: %.4f->%.4f', ...
        t0, t1, mean(x_raw), mean(x_lp), std(x_raw), std(x_lp)));
    xlabel('Time (s)'); ylabel('Current (PA1)');

    subplot(2,2,2);
    plot(f, mag_u, 'LineWidth', 1.0); hold on;
    plot(f, mag_y, 'LineWidth', 1.6); hold off;
    grid on;
    xlim([0, 100]);
    legend('Raw FFT', 'Low-Pass FFT', 'Location', 'best');
    title('FFT Comparison (0 - 100 Hz)');
    xlabel('Frequency (Hz)'); ylabel('Magnitude');

    subplot(2,1,2);
    semilogx(f_pos, mag_db(2:end), 'LineWidth', 1.2); hold on;
    semilogx(f_pos, mag_ref_db, '--', 'LineWidth', 1.8);
    xline(50,  ':r', '50 Hz',  'LabelVerticalAlignment', 'bottom');
    xline(100, ':y', '100 Hz', 'LabelVerticalAlignment', 'bottom');
    yline(-40, ':k', '-40 dB', 'LabelHorizontalAlignment', 'left');
    hold off;
    grid on;
    xlim([max(f_pos(1), 0.5), Fs/2]);
    ylim([-80, 15]);
    legend('Empirical Bode |Y(f)/U(f)|', 'Theoretical Reference', 'Location', 'southwest');
    title(sprintf('Bode Magnitude Comparison (Fp=%g Hz, Fst=%g Hz, Fs=%.0f Hz)', Fp, Fst, Fs));
    xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
end

% ==================== Local Functions ====================
function sigs = extract_all_signals(S)
    sigs = struct('label', {}, 't', {}, 'x', {}, 'name', {});
    fields = fieldnames(S);
    for i = 1:numel(fields)
        sigs = collect_vars(S.(fields{i}), fields{i}, sigs);
    end
end

function sigs = collect_vars(val, cur_name, sigs)
    if isa(val, 'Simulink.SimulationData.Dataset')
        for k = 1:val.numElements
            el = val.get(k);
            el_name = el.Name;
            if isempty(el_name) && isprop(el, 'BlockPath') && el.BlockPath.getLength > 0
                el_name = el.BlockPath.getBlock(el.BlockPath.getLength);
            end
            if isempty(el_name)
                el_name = sprintf('%s_%d', cur_name, k);
            end
            if isprop(el, 'Values')
                sigs = collect_vars(el.Values, el_name, sigs);
            end
        end
    elseif isa(val, 'timeseries')
        data = squeeze(val.Data);
        if size(data, 2) > 1 && size(data, 1) == numel(val.Time)
            for c = 1:size(data, 2)
                lbl = sprintf('%s_ch%d', cur_name, c);
                sigs(end+1) = struct('label', lbl, 't', val.Time(:), ...
                    'x', double(data(:, c)), 'name', lbl); %#ok<AGROW>
            end
        else
            sigs(end+1) = struct('label', cur_name, 't', val.Time(:), ...
                'x', double(data(:)), 'name', cur_name); %#ok<AGROW>
        end
    elseif isa(val, 'timetable')
        t_v = seconds(val.Time - val.Time(1));
        for c = 1:width(val)
            vname = val.Properties.VariableNames{c};
            sigs(end+1) = struct('label', vname, 't', t_v(:), ...
                'x', double(val{:, c}), 'name', vname); %#ok<AGROW>
        end
    elseif isstruct(val)
        if isfield(val, 'time') && isfield(val, 'signals') && isstruct(val.signals) && isfield(val.signals, 'values')
            vals = val.signals.values;
            for c = 1:size(vals, 2)
                lbl = sprintf('%s_ch%d', cur_name, c);
                sigs(end+1) = struct('label', lbl, 't', val.time(:), ...
                    'x', double(vals(:, c)), 'name', lbl); %#ok<AGROW>
            end
        else
            subf = fieldnames(val);
            for m = 1:numel(subf)
                sigs = collect_vars(val.(subf{m}), [cur_name '.' subf{m}], sigs);
            end
        end
    end
end