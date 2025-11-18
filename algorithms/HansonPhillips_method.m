function [Hs_wind, Tp_wind, Dm_wind, Hs_swell, Tp_swell, Dm_swell, S_wind_2D, S_swell_2D] = ...
    HansonPhillips_method(freq, theta, S_2D, U10, theta_wind)
% HansonPhillips_method - Hanson和Phillips方法：基于Komen判别式的二维谱分离
%
% 输入:
%   freq       - 频率向量 (Hz)
%   theta      - 方向向量 (度，数学约定：0度为东，逆时针)
%   S_2D       - 二维方向谱 S(f,θ) (m^2/Hz/度)
%   U10        - 10米高度风速 (m/s)
%   theta_wind - 风向 (度，数学约定或气象约定)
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
%   Hanson J L, Phillips O M. Automated analysis of ocean surface
%   directional wave spectra[J]. Journal of Atmospheric and Oceanic
%   Technology, 2001, 18(2): 277-293.
%
%   Komen G J, Hasselmann K, Hasselmann K. On the existence of a
%   fully developed wind-sea spectrum[J]. Journal of Physical
%   Oceanography, 1984, 14(8): 1271-1285.
%
% 原理:
%   使用Komen等提出的判别式区分风浪和涌浪
%   判别式: f_s = g/(2πC*U10*cos(θ-θ_wind)), |θ-θ_wind| < π/2
%   其中C是经验常数

    g = 9.81; % 重力加速度 (m/s^2)

    % 确保theta是列向量，freq是列向量
    if size(freq, 2) > size(freq, 1)
        freq = freq';
    end
    if size(theta, 2) > size(theta, 1)
        theta = theta';
    end

    % 频率和方向分辨率
    df = mean(diff(freq));
    dtheta = mean(diff(theta));

    % 初始化输出
    S_wind_2D = zeros(size(S_2D));
    S_swell_2D = zeros(size(S_2D));

    % === Komen判别式参数 ===
    % C是经验常数，Komen et al. (1984)建议值约为0.8-1.0
    % Hanson和Phillips使用0.8
    C_komen = 0.8;

    if U10 <= 0 || isnan(U10)
        % 无风速数据，使用简单的频率判据
        f_threshold = 0.15; % Hz
        for i_theta = 1:length(theta)
            for i_f = 1:length(freq)
                if freq(i_f) > f_threshold
                    S_wind_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                else
                    S_swell_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                end
            end
        end
    else
        % === 应用Komen判别式 ===
        for i_theta = 1:length(theta)
            % 计算波向与风向的夹角
            % 注意：需要统一角度约定
            % 假设theta和theta_wind都是气象约定（来向）
            delta_theta = abs(theta(i_theta) - theta_wind);

            % 归一化到[0, 180]度
            if delta_theta > 180
                delta_theta = 360 - delta_theta;
            end

            % 转换为弧度
            delta_theta_rad = delta_theta * pi / 180;

            for i_f = 1:length(freq)
                % Komen判别式
                % 如果波向与风向夹角小于90度，应用判别式
                if delta_theta < 90
                    % 计算分割频率
                    cos_delta = cos(delta_theta_rad);

                    if cos_delta > 0.01  % 避免除零
                        % 风浪分割频率
                        f_sep_komen = g / (2 * pi * C_komen * U10 * cos_delta);

                        % 判别：频率高于f_sep为风浪，低于为涌浪
                        if freq(i_f) >= f_sep_komen
                            S_wind_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                        else
                            S_swell_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                        end
                    else
                        % 接近90度，归为涌浪
                        S_swell_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                    end
                else
                    % 波向与风向夹角大于90度，归为涌浪
                    S_swell_2D(i_f, i_theta) = S_2D(i_f, i_theta);
                end
            end
        end
    end

    % === 计算风浪参数 ===
    if any(S_wind_2D(:) > 0)
        % 积分二维谱得到零阶矩
        m0_wind = sum(sum(S_wind_2D)) * df * dtheta;
        Hs_wind = 4 * sqrt(m0_wind);

        % 计算一维频谱（对方向积分）
        S_wind_1D = sum(S_wind_2D, 2) * dtheta;

        % 谱峰频率
        [~, idx_peak] = max(S_wind_1D);
        if S_wind_1D(idx_peak) > 0
            Tp_wind = 1 / freq(idx_peak);
        else
            Tp_wind = NaN;
        end

        % 主波向（加权平均）
        % 计算每个方向的能量
        E_theta_wind = sum(S_wind_2D, 1) * df;

        % 使用向量平均法计算主波向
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

    % === 计算涌浪参数 ===
    if any(S_swell_2D(:) > 0)
        % 积分二维谱得到零阶矩
        m0_swell = sum(sum(S_swell_2D)) * df * dtheta;
        Hs_swell = 4 * sqrt(m0_swell);

        % 计算一维频谱（对方向积分）
        S_swell_1D = sum(S_swell_2D, 2) * dtheta;

        % 谱峰频率
        [~, idx_peak] = max(S_swell_1D);
        if S_swell_1D(idx_peak) > 0
            Tp_swell = 1 / freq(idx_peak);
        else
            Tp_swell = NaN;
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
