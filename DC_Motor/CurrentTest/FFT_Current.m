%% วิเคราะห์สัญญาณ Current (PA1) (Time Domain + FFT ช่วง 2-12 s)
clear; clc; close all;

[files, path_name] = uigetfile('*.mat', ...
    'เลือกไฟล์ข้อมูลที่มีสัญญาณ Current (PA1)', 'MultiSelect', 'on');
if isequal(files, 0)
    disp('ยกเลิกการเลือกไฟล์');
    return;
end
if ischar(files)
    files = {files};
end

t_cut = 2.0;

for k = 1:numel(files)
    fname = files{k};
    S = load(fullfile(path_name, fname));
    sigs = extract_all_signals(S);
    if isempty(sigs)
        warning('ไม่พบสัญญาณในไฟล์ %s', fname);
        continue;
    end

    % ค้นหาสัญญาณที่ชื่อเข้าข่าย PA1 หรือ Current อัตโนมัติเป็นค่าเริ่มต้น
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
    x_u = interp1(sig.t, sig.x, t_u, 'linear', 'extrap');

    % Single-Sided FFT (ตัด DC ออกเพื่อดูความแกว่งและพีคนอยส์)
    N = numel(t_u);
    half_N = floor(N / 2);
    f = (0:half_N)' * (Fs / N);

    Y = fft(x_u - mean(x_u));
    mag = abs(Y(1:half_N+1)) / (N / 2);
    if numel(f) > 2
        mag(2:end-1) = 2 * mag(2:end-1);
    end

    % หา Top 5 ความถี่ที่มีพีคสูงสุด (ไม่นับ DC)
    mag_no_dc = mag;
    mag_no_dc(1) = 0;
    [top_vals, top_idx] = maxk(mag_no_dc, min(5, numel(mag_no_dc)));
    top_freqs = f(top_idx);

    fprintf('=== %s (%s) | Fs = %.1f Hz ===\n', fname, sig.name, Fs);
    fprintf('Mean = %.4f, Std = %.4f\n', mean(x_u), std(x_u));
    for r = 1:numel(top_freqs)
        fprintf('  Top %d: %.2f Hz (Mag = %.4f)\n', r, top_freqs(r), top_vals(r));
    end

    % พล็อตกราฟ
    figure('Name', ['Current FFT - ' fname], 'Color', 'w', ...
        'Position', [80+35*k, 70+35*k, 1240, 700]);

    subplot(2,1,1);
    plot(t_u, x_u, 'LineWidth', 1.2);
    grid on;
    title(sprintf('Current Time Domain (%.1f-%.1f s) | %s | %s (Mean = %.4f, Std = %.4f)', ...
        t0, t1, strrep(fname, '_', '\_'), strrep(sig.name, '_', '\_'), mean(x_u), std(x_u)));
    xlabel('Time (s)'); ylabel('Current (PA1)');

    subplot(2,2,3);
    plot(f, mag, 'LineWidth', 1.2);
    hold on;
    xline(50, '--r', '50 Hz', 'LabelVerticalAlignment', 'bottom');
    hold off;
    grid on;
    title('Current FFT Spectrum (0 - 100 Hz)');
    xlabel('Frequency (Hz)'); ylabel('Magnitude');
    xlim([0, 100]);

    subplot(2,2,4);
    plot(f, mag, 'LineWidth', 1.2);
    hold on;
    xline(50, '--r', '50 Hz', 'LabelVerticalAlignment', 'bottom');
    hold off;
    grid on;
    title(sprintf('Current FFT Spectrum (0 - %.0f Hz)', Fs/2));
    xlabel('Frequency (Hz)'); ylabel('Magnitude');
    xlim([0, Fs/2]);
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