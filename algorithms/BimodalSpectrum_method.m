function [f_sep, Hs_wind, Tp_wind, Hs_swell, Tp_swell, fit_params] = BimodalSpectrum_method(freq, S_f)
% BimodalSpectrum_method - 双峰谱方法：使用JONSWAP谱拟合
%
% 输入:
%   freq   - 频率向量 (Hz)
%   S_f    - 一维能量谱密度 (m^2/Hz)
%
% 输出:
%   f_sep      - 分割频率 (Hz)
%   Hs_wind    - 风浪有效波高 (m)
%   Tp_wind    - 风浪谱峰周期 (s)
%   Hs_swell   - 涌浪有效波高 (m)
%   Tp_swell   - 涌浪谱峰周期 (s)
%   fit_params - 拟合参数结构体
%
% 参考文献:
%   朱绍华, 于文太, 李广帅, 等. 基于双峰海浪谱的风浪和涌浪分离应用研究[J].
%   中国造船, 2017, 58(4): 160-167.
%
% 原理:
%   以Jonswap谱模拟海浪谱的高频峰和低频峰
%   分别表示双峰谱的风浪成分和涌浪成分

    g = 9.81; % 重力加速度 (m/s^2)
    df = mean(diff(freq));

    % === 步骤1: 识别谱峰 ===
    % 寻找两个主要峰值
    [peaks, locs] = findpeaks(S_f, 'MinPeakProminence', max(S_f)*0.05, ...
                              'NPeaks', 3, 'SortStr', 'descend');

    if isempty(locs)
        [peaks, locs] = max(S_f);
    end

    % 按频率排序峰值
    [locs_sorted, sort_idx] = sort(locs);
    peaks_sorted = peaks(sort_idx);

    % === 步骤2: 确定风浪峰和涌浪峰 ===
    if length(locs_sorted) >= 2
        % 假设低频峰为涌浪，高频峰为风浪
        fp_swell = freq(locs_sorted(1));
        fp_wind = freq(locs_sorted(2));
        S_peak_swell = peaks_sorted(1);
        S_peak_wind = peaks_sorted(2);

        % 如果只有一个显著峰值，判断其类型
        if S_peak_swell > 2 * S_peak_wind
            % 涌浪主导
            fp_swell = freq(locs_sorted(1));
            fp_wind = NaN;
        elseif S_peak_wind > 2 * S_peak_swell
            % 风浪主导
            fp_swell = NaN;
            fp_wind = freq(locs_sorted(1));
        end
    else
        % 只有一个峰
        fp_main = freq(locs_sorted(1));
        Tp_main = 1 / fp_main;

        % 根据周期判断类型
        if Tp_main > 10
            fp_swell = fp_main;
            fp_wind = NaN;
        else
            fp_swell = NaN;
            fp_wind = fp_main;
        end
    end

    % === 步骤3: 使用JONSWAP谱拟合每个峰 ===
    % JONSWAP谱定义:
    % S(f) = αg²/(2π)⁴ f⁻⁵ exp(-5/4(f/fp)⁻⁴) γ^exp(-(f-fp)²/(2σ²fp²))
    % 其中: γ是峰度因子，σ是谱宽参数

    S_wind_fit = zeros(size(freq));
    S_swell_fit = zeros(size(freq));

    % 涌浪峰拟合
    if ~isnan(fp_swell)
        % 初始参数猜测
        % alpha: 能量尺度参数
        % gamma: 峰度因子（涌浪通常较小，~1-2）
        Tp_swell = 1 / fp_swell;

        % 估计涌浪的能量
        % 找到涌浪峰附近的频率范围
        idx_swell_range = freq < fp_swell * 1.5;
        m0_swell_est = sum(S_f(idx_swell_range)) * df;
        Hs_swell_est = 4 * sqrt(m0_swell_est);

        % JONSWAP参数
        alpha_swell = 0.01;  % 初始猜测
        gamma_swell = 1.5;   % 涌浪峰度因子较小

        % 生成JONSWAP谱
        S_swell_fit = jonswap_spectrum(freq, Tp_swell, Hs_swell_est, gamma_swell);

        % 归一化到观测峰值
        S_swell_fit = S_swell_fit * (S_peak_swell / max(S_swell_fit));
    end

    % 风浪峰拟合
    if ~isnan(fp_wind)
        Tp_wind_temp = 1 / fp_wind;

        % 估计风浪的能量
        idx_wind_range = freq >= fp_swell * 0.8 | isnan(fp_swell);
        m0_wind_est = sum(S_f(idx_wind_range)) * df;
        Hs_wind_est = 4 * sqrt(m0_wind_est);

        % JONSWAP参数
        gamma_wind = 3.3;  % 风浪峰度因子较大

        % 生成JONSWAP谱
        S_wind_fit = jonswap_spectrum(freq, Tp_wind_temp, Hs_wind_est, gamma_wind);

        % 归一化到观测峰值
        S_wind_fit = S_wind_fit * (S_peak_wind / max(S_wind_fit));
    end

    % === 步骤4: 确定分割频率 ===
    % 分割频率是两个拟合谱交点或涌浪谱的高频截止
    if ~isnan(fp_swell) && ~isnan(fp_wind)
        % 寻找两个谱的交点
        diff_spec = abs(S_wind_fit - S_swell_fit);
        % 在两个峰之间寻找交点
        idx_between = freq > fp_swell & freq < fp_wind;
        if any(idx_between)
            [~, idx_cross] = min(diff_spec(idx_between));
            idx_cross_global = find(idx_between, 1, 'first') + idx_cross - 1;
            f_sep = freq(idx_cross_global);
        else
            % 使用两峰的中点
            f_sep = (fp_swell + fp_wind) / 2;
        end
    elseif ~isnan(fp_swell)
        % 只有涌浪峰
        f_sep = fp_swell * 1.5;
    elseif ~isnan(fp_wind)
        % 只有风浪峰
        f_sep = fp_wind * 0.7;
    else
        % 默认分割
        [~, idx_peak] = max(S_f);
        f_sep = freq(idx_peak) * 1.2;
    end

    % 确保分割频率在有效范围内
    f_sep = max(min(f_sep, max(freq) * 0.9), min(freq));

    % === 步骤5: 分离风浪和涌浪 ===
    idx_sep = find(freq >= f_sep, 1, 'first');
    if isempty(idx_sep)
        idx_sep = length(freq);
    end

    S_swell = zeros(size(S_f));
    S_swell(1:idx_sep-1) = S_f(1:idx_sep-1);

    S_wind = zeros(size(S_f));
    S_wind(idx_sep:end) = S_f(idx_sep:end);

    % 计算最终参数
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

    % 保存拟合参数
    fit_params.fp_wind = fp_wind;
    fit_params.fp_swell = fp_swell;
    fit_params.S_wind_fit = S_wind_fit;
    fit_params.S_swell_fit = S_swell_fit;

end

% === 辅助函数: JONSWAP谱 ===
function S = jonswap_spectrum(f, Tp, Hs, gamma)
    % JONSWAP谱计算
    % 输入:
    %   f  - 频率向量 (Hz)
    %   Tp - 谱峰周期 (s)
    %   Hs - 有效波高 (m)
    %   gamma - 峰度因子
    %
    % 输出:
    %   S - 谱密度 (m^2/Hz)

    g = 9.81;
    fp = 1 / Tp;

    % JONSWAP参数
    sigma = ones(size(f));
    sigma(f <= fp) = 0.07;
    sigma(f > fp) = 0.09;

    % 计算α使得Hs匹配
    % Hs = 4*sqrt(m0)，需要调整α
    alpha = 5 * Hs^2 * fp^4 / g^2;

    % JONSWAP谱公式
    % S(f) = α*g²/(2π)⁴/f⁵ * exp(-1.25*(fp/f)⁴) * γ^exp(-(f-fp)²/(2σ²fp²))
    A = alpha * g^2 / (2*pi)^4;

    S = A ./ f.^5 .* exp(-1.25 * (fp ./ f).^4);

    % 峰度增强因子
    r = exp(-(f - fp).^2 ./ (2 * sigma.^2 * fp^2));
    S = S .* gamma.^r;

    % 避免NaN和Inf
    S(isnan(S) | isinf(S)) = 0;
end
