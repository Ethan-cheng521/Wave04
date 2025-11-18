function [Hs_wind, Tp_wind, Dm_wind, Hs_swell, Tp_swell, Dm_swell, S_wind_2D, S_swell_2D] = ...
    WWIII_method(freq, theta, S_2D, U10, theta_wind)
% WWIII_method - WAVEWATCH III方法：基于谱矩的风涌浪分离
%
% 输入:
%   freq       - 频率向量 (Hz)
%   theta      - 方向向量 (度)
%   S_2D       - 二维方向谱 S(f,θ) (m^2/Hz/度)
%   U10        - 10米高度风速 (m/s)
%   theta_wind - 风向 (度)
%
% 输出:
%   Hs_wind    - 风浪有效波高 (m)
%   Tp_wind    - 风浪谱峰周期 (s)
%   Dm_wind    - 风浪主波向 (度)
%   Hs_swell   - 涌浪有效波高 (m)
%   Tp_swell   - 涌浪谱峰周期 (s)
%   Dm_swell   - 涌浪主波向 (度)
%   S_wind_2D  - 风浪二维谱
%   S_swell_2D - 涌浪二维谱
%
% 参考文献:
%   Tolman H L, Abdolali A, Accensi M, et al. User manual and system
%   documentation of WAVEWATCH III® version 6.07[M]. USA: NOAA, 2019.
%
% 原理:
%   计算风浪、涌浪的海浪谱n阶矩
%   mn = ∫∫ f^n S(f,θ) df dθ
%   H = 4*sqrt(m0)
%   T = m0/m1 (平均周期) 或 T = sqrt(m0/m2) (零跨周期)

    g = 9.81; % 重力加速度 (m/s^2)

    % 确保freq和theta是列向量
    if size(freq, 2) > size(freq, 1)
        freq = freq';
    end
    if size(theta, 2) > size(theta, 1)
        theta = theta';
    end

    % 频率和方向分辨率
    df = mean(diff(freq));
    dtheta = mean(diff(theta));

    % 初始化
    S_wind_2D = zeros(size(S_2D));
    S_swell_2D = zeros(size(S_2D));

    % === WAVEWATCH III的风涌浪分离准则 ===
    % 基于以下三个条件的组合:
    % 1. 频率判别：使用Pierson-Moskowitz关系
    % 2. 方向判别：波向与风向的一致性
    % 3. 波龄判别：相速度与风速的比值

    if U10 <= 0 || isnan(U10)
        % 无风速数据时的简单判别
        f_cutoff = 0.15; % Hz

        for i_theta = 1:length(theta)
            for i_f = 1:length(freq)
                if freq(i_f) > f_cutoff
                    S_wind_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                else
                    S_swell_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                end
            end
        end
    else
        % === WAVEWATCH III完整判别准则 ===

        % 参数设置（基于WAVEWATCH III文档）
        % 风浪的最大波龄阈值
        wave_age_max = 1.2;

        % 方向偏差阈值（度）
        dir_threshold = 90;

        for i_theta = 1:length(theta)
            % 计算波向与风向的夹角
            delta_theta = abs(theta(i_theta) - theta_wind);
            if delta_theta > 180
                delta_theta = 360 - delta_theta;
            end

            for i_f = 1:length(freq)
                % 计算相速度（深水波假设）
                Cp = g / (2 * pi * freq(i_f));

                % 计算波龄
                wave_age = Cp / U10;

                % === WAVEWATCH III风浪判别准则 ===
                % 1. 波龄条件：wave_age < wave_age_max
                % 2. 方向条件：|θ - θ_wind| < dir_threshold

                is_windsea = false;

                % 准则1：波龄判别
                if wave_age < wave_age_max
                    % 准则2：方向判别
                    if delta_theta < dir_threshold
                        is_windsea = true;
                    end
                end

                % 额外的频率限制
                % 根据PM谱，完全发展海况的谱峰频率
                fp_PM = 0.13 * g / U10;

                % WAVEWATCH III使用的额外判据
                % 如果频率显著高于PM谱峰频率的2倍，可能是高频风浪
                if freq(i_f) > fp_PM * 2.5
                    % 高频成分：如果方向接近，可以是风浪
                    if delta_theta < 60
                        is_windsea = true;
                    end
                end

                % 如果频率非常低，即使波龄小也归为涌浪
                % 周期大于20秒的波通常是远洋涌浪
                if freq(i_f) < 0.05  % T > 20s
                    is_windsea = false;
                end

                % 分配到风浪或涌浪
                if is_windsea
                    S_wind_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                else
                    S_swell_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                end
            end
        end
    end

    % === 计算风浪参数（使用谱矩方法）===
    if any(S_wind_2D(:) > 0)
        % 计算各阶谱矩
        % m_n = ∫∫ f^n * S(f,θ) df dθ
        m0_wind = 0;
        m1_wind = 0;
        m2_wind = 0;

        for i_f = 1:length(freq)
            for i_theta = 1:length(theta)
                m0_wind = m0_wind + S_wind_2D(i_f, i_theta) * df * dtheta;
                m1_wind = m1_wind + freq(i_f) * S_wind_2D(i_f, i_theta) * df * dtheta;
                m2_wind = m2_wind + freq(i_f)^2 * S_wind_2D(i_f, i_theta) * df * dtheta;
            end
        end

        % 有效波高
        Hs_wind = 4 * sqrt(m0_wind);

        % 平均周期（两种定义）
        if m1_wind > 0
            Tm01_wind = m0_wind / m1_wind;  % 平均周期
        else
            Tm01_wind = NaN;
        end

        if m2_wind > 0
            Tm02_wind = sqrt(m0_wind / m2_wind);  % 零跨周期
        else
            Tm02_wind = NaN;
        end

        % 计算谱峰周期
        S_wind_1D = sum(S_wind_2D, 2) * dtheta;
        [~, idx_peak] = max(S_wind_1D);
        if S_wind_1D(idx_peak) > 0
            Tp_wind = 1 / freq(idx_peak);
        else
            Tp_wind = Tm01_wind;  % 如果没有明显谱峰，使用平均周期
        end

        % 主波向（能量加权）
        E_theta_wind = sum(S_wind_2D, 1) * df;

        % 向量平均法
        sin_sum = sum(E_theta_wind .* sin(theta' * pi/180));
        cos_sum = sum(E_theta_wind .* cos(theta' * pi/180));

        if abs(sin_sum) > eps || abs(cos_sum) > eps
            Dm_wind = atan2(sin_sum, cos_sum) * 180/pi;
            if Dm_wind < 0
                Dm_wind = Dm_wind + 360;
            end
        else
            Dm_wind = NaN;
        end
    else
        Hs_wind = 0;
        Tp_wind = NaN;
        Dm_wind = NaN;
    end

    % === 计算涌浪参数（使用谱矩方法）===
    if any(S_swell_2D(:) > 0)
        % 计算各阶谱矩
        m0_swell = 0;
        m1_swell = 0;
        m2_swell = 0;

        for i_f = 1:length(freq)
            for i_theta = 1:length(theta)
                m0_swell = m0_swell + S_swell_2D(i_f, i_theta) * df * dtheta;
                m1_swell = m1_swell + freq(i_f) * S_swell_2D(i_f, i_theta) * df * dtheta;
                m2_swell = m2_swell + freq(i_f)^2 * S_swell_2D(i_f, i_theta) * df * dtheta;
            end
        end

        % 有效波高
        Hs_swell = 4 * sqrt(m0_swell);

        % 平均周期
        if m1_swell > 0
            Tm01_swell = m0_swell / m1_swell;
        else
            Tm01_swell = NaN;
        end

        if m2_swell > 0
            Tm02_swell = sqrt(m0_swell / m2_swell);
        else
            Tm02_swell = NaN;
        end

        % 谱峰周期
        S_swell_1D = sum(S_swell_2D, 2) * dtheta;
        [~, idx_peak] = max(S_swell_1D);
        if S_swell_1D(idx_peak) > 0
            Tp_swell = 1 / freq(idx_peak);
        else
            Tp_swell = Tm01_swell;
        end

        % 主波向
        E_theta_swell = sum(S_swell_2D, 1) * df;

        sin_sum = sum(E_theta_swell .* sin(theta' * pi/180));
        cos_sum = sum(E_theta_swell .* cos(theta' * pi/180));

        if abs(sin_sum) > eps || abs(cos_sum) > eps
            Dm_swell = atan2(sin_sum, cos_sum) * 180/pi;
            if Dm_swell < 0
                Dm_swell = Dm_swell + 360;
            end
        else
            Dm_swell = NaN;
        end
    else
        Hs_swell = 0;
        Tp_swell = NaN;
        Dm_swell = NaN;
    end

end
