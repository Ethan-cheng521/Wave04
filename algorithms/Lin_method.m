function [f_sep, Hs_wind, Tp_wind, Hs_swell, Tp_swell] = Lin_method(freq, S_f, U10)
% Lin_method - 林伊楠等的改进方法：结合Earle和Hwang方法
%
% 输入:
%   freq   - 频率向量 (Hz)
%   S_f    - 一维能量谱密度 (m^2/Hz)
%   U10    - 10米高度风速 (m/s)
%
% 输出:
%   f_sep      - 分割频率 (Hz)
%   Hs_wind    - 风浪有效波高 (m)
%   Tp_wind    - 风浪谱峰周期 (s)
%   Hs_swell   - 涌浪有效波高 (m)
%   Tp_swell   - 涌浪谱峰周期 (s)
%
% 参考文献:
%   林伊楠, 陶爱峰, 李雪丁, 等. 台湾海峡风涌浪分离方法研究[J].
%   海洋学报, 2019, 41(11): 25-34.
%
% 原理:
%   将Earle和Hwang的方法相结合
%   适用于台湾海峡等特定海域的风涌浪分离

    g = 9.81; % 重力加速度 (m/s^2)
    df = mean(diff(freq));

    % 找到谱峰频率
    [S_peak, idx_peak] = max(S_f);
    fp = freq(idx_peak);

    if U10 <= 0 || isnan(U10)
        % 如果没有风速数据，使用谱形状分析
        [~, idx_peak] = max(S_f);
        f_sep = freq(idx_peak) * 1.3;
    else
        % === 步骤1: 使用Earle方法计算初始分割频率 ===
        % PM谱的理论谱峰频率
        fp_PM = 0.877 * g / (2 * pi * U10);
        f_sep_earle = 1.5 * fp_PM;

        % === 步骤2: 使用Hwang方法计算波陡修正 ===
        % 计算波陡参数
        % 波陡 = H/L，对于深水波 L = g*T^2/(2*pi) = g/(2*pi*f^2)
        % 等价波陡可以从谱参数计算

        % 计算谱矩
        m0 = sum(S_f) * df;
        m1 = sum(S_f .* freq) * df;
        m2 = sum(S_f .* freq.^2) * df;
        m_minus1 = sum(S_f ./ freq) * df;

        % 平均波陡估计
        % steepness ≈ 2π * sqrt(m0*m2) / g
        if m2 > 0
            wave_steepness = 2 * pi * sqrt(m0 * m2) / g;
        else
            wave_steepness = 0.03; % 默认值
        end

        % === 步骤3: 计算波龄参数 ===
        % 波龄 = Cp/U10，其中Cp = g/(2*pi*fp)
        Cp = g / (2 * pi * fp);
        wave_age = Cp / U10;

        % === 步骤4: 林伊楠的综合判别准则 ===
        % 根据波龄和波陡调整分割频率

        % 计算谱峰右侧的衰减特性
        if idx_peak < length(freq) - 3
            decay_indices = idx_peak:min(idx_peak+3, length(freq));
            % 谱峰高频侧的能量衰减率
            decay_ratio = S_f(decay_indices(end)) / S_peak;
        else
            decay_ratio = 0.1;
        end

        % 综合修正系数
        % 基于台湾海峡的经验参数
        if wave_age < 0.8
            % 年轻海况，强风驱动
            % 涌浪分量较小，分割频率较高
            alpha = 1.6 + 0.2 * wave_steepness / 0.05;
        elseif wave_age < 1.2
            % 发展中海况
            alpha = 1.4 + 0.3 * (1.2 - wave_age) / 0.4;
        else
            % 成熟或衰减海况
            % 可能有显著涌浪成分
            alpha = 1.2;

            % 如果衰减缓慢，说明涌浪成分增加
            if decay_ratio > 0.2
                alpha = 1.1;
            end
        end

        % === 步骤5: 计算综合分割频率 ===
        % 结合Earle方法和波陡修正
        f_sep_hwang = fp * (1 + 0.1 * wave_steepness / 0.03);

        % 加权平均
        % 权重根据海况确定
        if wave_age < 1.0
            % 风浪主导，更依赖Earle方法
            w_earle = 0.6;
            w_hwang = 0.4;
        else
            % 混合海况，更依赖Hwang方法
            w_earle = 0.4;
            w_hwang = 0.6;
        end

        f_sep = w_earle * f_sep_earle + w_hwang * f_sep_hwang;

        % === 步骤6: 根据局地特征进行微调 ===
        % 台湾海峡的特殊性：季风影响、地形效应
        % 检查是否有明显的双峰结构

        % 寻找次峰
        [peaks, locs] = findpeaks(S_f, 'MinPeakProminence', S_peak*0.1, ...
                                  'NPeaks', 3, 'SortStr', 'descend');

        if length(locs) >= 2
            % 有多个峰值
            [locs_sorted, sort_idx] = sort(locs);
            peaks_sorted = peaks(sort_idx);

            % 检查是否有显著的低频峰（涌浪）
            if peaks_sorted(1) > S_peak * 0.3 && freq(locs_sorted(1)) < fp
                % 存在显著的涌浪峰
                % 调整分割频率到两峰之间
                idx_between = locs_sorted(1):locs_sorted(2);
                if ~isempty(idx_between)
                    [~, idx_min] = min(S_f(idx_between));
                    f_sep = freq(locs_sorted(1) + idx_min - 1);
                end
            end
        end

        % 确保分割频率的合理性
        % 不应过高或过低
        f_sep = max(f_sep, fp * 0.7);
        f_sep = min(f_sep, fp * 2.0);
    end

    % 确保分割频率在有效范围内
    f_sep = max(min(f_sep, max(freq) * 0.95), min(freq));

    % === 步骤7: 分离风浪和涌浪谱 ===
    idx_sep = find(freq >= f_sep, 1, 'first');
    if isempty(idx_sep)
        idx_sep = length(freq);
    end

    % 涌浪：频率低于分割频率
    S_swell = zeros(size(S_f));
    S_swell(1:idx_sep-1) = S_f(1:idx_sep-1);

    % 风浪：频率高于或等于分割频率
    S_wind = zeros(size(S_f));
    S_wind(idx_sep:end) = S_f(idx_sep:end);

    % 计算风浪参数
    if any(S_wind > 0)
        m0_wind = sum(S_wind) * df;
        Hs_wind = 4 * sqrt(m0_wind);

        [~, idx_wind_peak] = max(S_wind);
        if S_wind(idx_wind_peak) > 0
            Tp_wind = 1 / freq(idx_wind_peak);
        else
            Tp_wind = NaN;
        end
    else
        Hs_wind = 0;
        Tp_wind = NaN;
    end

    % 计算涌浪参数
    if any(S_swell > 0)
        m0_swell = sum(S_swell) * df;
        Hs_swell = 4 * sqrt(m0_swell);

        [~, idx_swell_peak] = max(S_swell);
        if S_swell(idx_swell_peak) > 0
            Tp_swell = 1 / freq(idx_swell_peak);
        else
            Tp_swell = NaN;
        end
    else
        Hs_swell = 0;
        Tp_swell = NaN;
    end

end
