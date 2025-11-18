function [f_sep, Hs_wind, Tp_wind, Hs_swell, Tp_swell] = PM_method(freq, S_f, U10)
% PM_method - Earle方法：基于PM风浪谱的风涌浪分离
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
%   Earle M D. Development of algorithms for separation of sea and swell[R].
%   National Data Buoy Center Tech, 1984: 53.
%
% 原理:
%   基于PM谱理论，完全发展的风浪谱峰频率为：
%   fp = g / (2*pi*U10) * 0.877
%   分割频率取为谱峰频率的某个倍数

    g = 9.81; % 重力加速度 (m/s^2)

    % 计算PM谱的理论谱峰频率
    % PM谱: fp = 0.877*g/(2*pi*U10) 或简化为 fp = 1.4/U10
    if U10 > 0
        fp_PM = 0.877 * g / (2 * pi * U10);
    else
        % 如果风速为0，使用观测谱峰
        [~, idx_peak] = max(S_f);
        fp_PM = freq(idx_peak);
    end

    % Earle (1984)建议分割频率为谱峰频率的1.5倍
    % 这基于经验观察：风浪能量主要集中在fp以下，涌浪在更低频
    f_sep = 1.5 * fp_PM;

    % 确保分割频率在有效范围内
    f_sep = max(min(f_sep, max(freq)), min(freq));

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

        % 计算风浪谱峰周期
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

        % 计算涌浪谱峰周期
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
