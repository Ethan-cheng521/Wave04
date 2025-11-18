function [f_sep, Hs_wind, Tp_wind, Hs_swell, Tp_swell, partition_info] = JP_method(freq, S_f, U10, theta_wind)
% JP_method - Portilla方法：谱分解和波系统识别
%
% 输入:
%   freq       - 频率向量 (Hz)
%   S_f        - 一维能量谱密度 (m^2/Hz)
%   U10        - 10米高度风速 (m/s)
%   theta_wind - 风向 (度，可选)
%
% 输出:
%   f_sep          - 分割频率 (Hz)
%   Hs_wind        - 风浪有效波高 (m)
%   Tp_wind        - 风浪谱峰周期 (s)
%   Hs_swell       - 涌浪有效波高 (m)
%   Tp_swell       - 涌浪谱峰周期 (s)
%   partition_info - 分解的波系统信息结构体
%
% 参考文献:
%   Portilla J, Ocampo-Torres F J, Monbaliu J. Spectral partitioning
%   and identification of wind sea and swell[J]. Journal of Atmospheric
%   and Oceanic Technology, 2009, 26(1): 107-122.
%
% 原理:
%   1. 将海浪频谱划分为多个波系统（谱分解）
%   2. 基于风浪的超射特性识别每个波系统为风浪或涌浪

    if nargin < 4
        theta_wind = NaN;
    end

    g = 9.81; % 重力加速度 (m/s^2)
    df = mean(diff(freq));

    % === 步骤1: 谱分解 - 识别局部峰值 ===
    % 使用局部极大值检测识别谱峰
    min_prominence = max(S_f) * 0.05; % 峰值显著性阈值
    [peaks, locs] = findpeaks(S_f, 'MinPeakProminence', min_prominence);

    if isempty(locs)
        % 如果没有找到峰值，使用全局最大值
        [peaks, locs] = max(S_f);
    end

    % === 步骤2: 为每个峰值分配能量 ===
    % 使用分水岭方法或简单的频率区间划分
    n_partitions = length(locs);
    partitions = cell(n_partitions, 1);

    % 计算每个分区的边界
    boundaries = zeros(n_partitions + 1, 1);
    boundaries(1) = 1;
    boundaries(end) = length(freq);

    if n_partitions > 1
        for i = 1:n_partitions-1
            % 在两个峰值之间找最小值
            idx_start = locs(i);
            idx_end = locs(i+1);
            [~, min_idx] = min(S_f(idx_start:idx_end));
            boundaries(i+1) = idx_start + min_idx - 1;
        end
    end

    % === 步骤3: 对每个波系统进行风浪/涌浪识别 ===
    partition_info = struct('fp', {}, 'Hs', {}, 'Tp', {}, 'type', {}, ...
                           'f_range', {}, 'energy', {});

    for i = 1:n_partitions
        idx_start = boundaries(i);
        idx_end = boundaries(i+1);

        % 提取该分区的谱
        S_partition = zeros(size(S_f));
        S_partition(idx_start:idx_end) = S_f(idx_start:idx_end);

        % 计算该分区的参数
        m0_part = sum(S_partition) * df;
        Hs_part = 4 * sqrt(m0_part);

        % 峰值频率
        [~, peak_idx] = max(S_partition);
        fp_part = freq(peak_idx);
        Tp_part = 1 / fp_part;

        % === Portilla的风浪判别准则 ===
        % 基于波龄的判别
        if U10 > 0 && ~isnan(U10)
            % 计算相速度
            Cp = g / (2 * pi * fp_part);

            % 波龄
            wave_age = Cp / U10;

            % Portilla et al. (2009)的判别准则:
            % 1. 波龄 < 1.2: 风浪
            % 2. 检查频率是否在风浪频率范围内
            % 3. 能量是否显著

            % 理论风浪峰值频率范围 (考虑fetch限制)
            % 对于完全发展: fp = 0.13*g/U10 到 0.16*g/U10
            fp_PM_min = 0.10 * g / U10;  % 扩展下限
            fp_PM_max = 0.20 * g / U10;  % 扩展上限

            % 判别条件
            is_windsea = false;

            % 条件1: 波龄判别
            if wave_age < 1.2
                is_windsea = true;
            end

            % 条件2: 频率范围判别
            if fp_part >= fp_PM_min && fp_part <= fp_PM_max
                is_windsea = true;
            end

            % 条件3: 如果能量很小，归为涌浪
            if Hs_part < 0.1
                is_windsea = false;
            end

            % 条件4: 非常低频的波（T > 15s）通常是涌浪
            if Tp_part > 15
                is_windsea = false;
            end

            type_str = 'swell';
            if is_windsea
                type_str = 'wind';
            end
        else
            % 无风速数据时的简单判别
            % 使用频率判据：高频为风浪，低频为涌浪
            if fp_part > 0.15  % > 0.15 Hz (T < 6.7s)
                type_str = 'wind';
            else
                type_str = 'swell';
            end
        end

        % 保存分区信息
        partition_info(i).fp = fp_part;
        partition_info(i).Hs = Hs_part;
        partition_info(i).Tp = Tp_part;
        partition_info(i).type = type_str;
        partition_info(i).f_range = [freq(idx_start), freq(idx_end)];
        partition_info(i).energy = m0_part;
    end

    % === 步骤4: 汇总风浪和涌浪 ===
    S_wind = zeros(size(S_f));
    S_swell = zeros(size(S_f));

    for i = 1:n_partitions
        idx_start = boundaries(i);
        idx_end = boundaries(i+1);

        if strcmp(partition_info(i).type, 'wind')
            S_wind(idx_start:idx_end) = S_f(idx_start:idx_end);
        else
            S_swell(idx_start:idx_end) = S_f(idx_start:idx_end);
        end
    end

    % 计算分割频率（风浪和涌浪的边界）
    % 找到风浪和涌浪之间的过渡点
    transition_points = [];
    for i = 1:n_partitions-1
        if ~strcmp(partition_info(i).type, partition_info(i+1).type)
            transition_points = [transition_points, boundaries(i+1)];
        end
    end

    if ~isempty(transition_points)
        f_sep = freq(transition_points(1));
    else
        % 如果没有过渡点，使用主导波系统的边界
        if any(strcmp({partition_info.type}, 'wind'))
            wind_idx = find(strcmp({partition_info.type}, 'wind'), 1, 'first');
            f_sep = partition_info(wind_idx).f_range(1);
        else
            % 全部是涌浪，使用最高频的分区边界
            f_sep = partition_info(end).f_range(1);
        end
    end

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
