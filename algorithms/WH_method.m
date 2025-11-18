function [f_sep, Hs_wind, Tp_wind, Hs_swell, Tp_swell] = WH_method(freq, S_f, U10)
% WH_method - Wang和Hwang方法：基于波陡函数的风涌浪分离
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
%   Wang D W, Hwang P A. An operational method for separating wind sea
%   and swell from ocean wave spectra[J]. Journal of Atmospheric and
%   Oceanic Technology, 2001, 18(12): 2052-2062.
%
% 原理:
%   涌浪波陡小于风浪波陡
%   构造波陡函数，建立峰值频率与分割频率的定量关系

    g = 9.81; % 重力加速度 (m/s^2)

    % 找到谱峰频率
    [S_peak, idx_peak] = max(S_f);
    fp = freq(idx_peak);

    if U10 <= 0
        % 如果没有风速数据，使用经验公式
        f_sep = fp * 1.2;
    else
        % Wang和Hwang (2001)的波陡参数
        % 波陡定义为: δ = k*a，其中k是波数，a是波幅
        % 对于深水波: k = 2*pi*f^2/g

        % 计算理论风浪峰值频率 (使用JONSWAP关系)
        % fp_wind = 3.5 * g / (2*pi*U10)

        % 根据Pierson-Moskowitz关系
        % 完全发展海况下: U10 = 0.71 * g / (2*pi*fp)

        % Wang和Hwang的分割频率公式
        % f_sep = min(fp, f_PM) * α
        % 其中α是根据波陡确定的系数，一般取1.2-1.5

        % 计算PM谱峰频率
        fp_PM = 0.13 * g / U10;  % 简化的PM关系

        % 波陡判别
        % 高频部分的能量衰减率
        if idx_peak < length(freq) - 5
            % 计算谱峰右侧的衰减率
            decay_indices = idx_peak:min(idx_peak+5, length(freq));
            if length(decay_indices) > 2
                % 使用对数衰减率
                log_S = log(S_f(decay_indices) + eps);
                p = polyfit(freq(decay_indices), log_S, 1);
                decay_rate = abs(p(1));
            else
                decay_rate = 5; % 默认值
            end
        else
            decay_rate = 5; % 默认值
        end

        % 根据衰减率调整分割系数
        % 快速衰减(>5)表示风浪，慢衰减(<3)表示涌浪
        if decay_rate > 5
            alpha = 1.5;  % 风浪主导
        elseif decay_rate < 3
            alpha = 1.1;  % 涌浪主导
        else
            alpha = 1.2 + 0.3 * (decay_rate - 3) / 2;  % 混合海况
        end

        % 计算分割频率
        f_sep = min(fp, fp_PM) * alpha;
    end

    % 确保分割频率在有效范围内
    f_sep = max(min(f_sep, max(freq) * 0.9), min(freq));

    % 分离风浪和涌浪谱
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
        df = mean(diff(freq));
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
        df = mean(diff(freq));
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
