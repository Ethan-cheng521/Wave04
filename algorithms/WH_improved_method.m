function [f_sep, Hs_wind, Tp_wind, Hs_swell, Tp_swell] = WH_improved_method(freq, S_f, U10)
% WH_improved_method - 改进的Wang-Hwang方法：谱积分方法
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
%   Hwang P A, Ocampo-Torres F J, García-Nava H. Wind sea and swell
%   separation of 1D wave spectrum by a spectrum integration method[J].
%   Journal of Atmospheric and Oceanic Technology, 2012, 29(1): 116-128.
%
% 原理:
%   使用谱积分方法，通过累积能量分布来确定分割频率
%   考虑风速和谱形状特征

    g = 9.81; % 重力加速度 (m/s^2)

    % 计算频率间隔
    df = mean(diff(freq));

    % 计算总能量
    m0_total = sum(S_f) * df;

    % 找到谱峰
    [S_peak, idx_peak] = max(S_f);
    fp = freq(idx_peak);

    if U10 <= 0 || isnan(U10)
        % 无风速数据时使用谱形状分析
        % 使用累积能量方法
        cum_energy = cumsum(S_f) * df;
        cum_energy_norm = cum_energy / m0_total;

        % 寻找能量累积曲线的拐点
        % 涌浪通常占据低频部分
        if idx_peak > 3
            % 在谱峰之前寻找合适的分割点
            d2_cum = diff(diff(cum_energy_norm(1:idx_peak)));
            [~, idx_inflection] = max(abs(d2_cum));
            idx_sep = idx_inflection + 1;
        else
            idx_sep = max(round(idx_peak * 1.3), idx_peak + 1);
        end

        f_sep = freq(min(idx_sep, length(freq)));
    else
        % 使用Hwang et al. (2012)的改进方法

        % 步骤1: 计算特征波龄
        % 波龄参数: Cp/U10，其中Cp = g/(2*pi*fp)是相速度
        Cp = g / (2 * pi * fp);
        wave_age = Cp / U10;

        % 步骤2: 根据波龄确定海况类型
        % wave_age < 1.2: 年轻海况(wind sea dominated)
        % wave_age > 1.2: 成熟海况(可能有涌浪)

        % 步骤3: 计算谱形状参数
        % 计算各阶矩
        m0 = sum(S_f) * df;
        m1 = sum(S_f .* freq) * df;
        m2 = sum(S_f .* freq.^2) * df;
        m_minus1 = sum(S_f ./ freq) * df;

        % 平均频率和平均周期
        fm = m1 / m0;  % 平均频率
        Tm = m0 / m1;  % 平均周期

        % 步骤4: 使用谱积分方法确定分割频率
        % 计算累积归一化能量
        cum_S = cumsum(S_f) * df;
        cum_S_norm = cum_S / m0;

        % 计算归一化频率谱矩函数
        % F(f) = ∫[0 to f] S(f')df' / ∫[0 to ∞] S(f')df'

        if wave_age < 1.2
            % 年轻海况：风浪主导
            % 分割频率在谱峰附近
            % 使用更陡峭的判据
            threshold = 0.5;  % 50%能量阈值
            idx_sep = find(cum_S_norm >= threshold, 1, 'first');

            if isempty(idx_sep) || idx_sep <= idx_peak
                idx_sep = min(round(idx_peak * 1.5), length(freq));
            end
        else
            % 成熟或涌浪主导海况
            % 使用谱形状识别涌浪成分

            % 计算频率的局部能量集中度
            window_size = max(3, round(length(freq) / 20));
            local_energy = zeros(size(S_f));

            for i = 1:length(freq)
                idx_start = max(1, i - window_size);
                idx_end = min(length(freq), i + window_size);
                local_energy(i) = sum(S_f(idx_start:idx_end));
            end

            % 寻找局部能量的极小值（可能的分割点）
            [~, local_min_idx] = findpeaks(-local_energy);

            if ~isempty(local_min_idx)
                % 选择谱峰右侧最近的极小值
                valid_mins = local_min_idx(local_min_idx > idx_peak);
                if ~isempty(valid_mins)
                    idx_sep = valid_mins(1);
                else
                    % 使用经验公式
                    idx_sep = min(round(idx_peak * 1.3), length(freq));
                end
            else
                % 使用波龄的经验关系
                % f_sep = fp * (1 + 0.3*wave_age)
                f_sep_temp = fp * (1 + 0.3 * min(wave_age, 3));
                idx_sep = find(freq >= f_sep_temp, 1, 'first');
                if isempty(idx_sep)
                    idx_sep = min(round(idx_peak * 1.3), length(freq));
                end
            end
        end

        f_sep = freq(min(idx_sep, length(freq)));

        % 确保分割频率的合理性
        % 分割频率应该在 fp 到 2*fp 之间
        f_sep = max(f_sep, fp * 0.8);
        f_sep = min(f_sep, fp * 2.5);
    end

    % 确保分割频率在有效范围内
    f_sep = max(min(f_sep, max(freq) * 0.95), min(freq));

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
