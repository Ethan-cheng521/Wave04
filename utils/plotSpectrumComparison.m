function plotSpectrumComparison(freq, S_f, f_sep, method_name, figHandle)
% plotSpectrumComparison - 绘制频谱分离对比图
%
% 输入:
%   freq        - 频率向量 (Hz)
%   S_f         - 能量谱密度 (m^2/Hz)
%   f_sep       - 分割频率 (Hz)
%   method_name - 方法名称
%   figHandle   - 图形句柄（可选）

    if nargin < 5
        figHandle = figure();
    else
        figure(figHandle);
    end

    % 分离风浪和涌浪谱
    idx_sep = find(freq >= f_sep, 1, 'first');
    if isempty(idx_sep)
        idx_sep = length(freq);
    end

    S_swell = zeros(size(S_f));
    S_swell(1:idx_sep-1) = S_f(1:idx_sep-1);

    S_wind = zeros(size(S_f));
    S_wind(idx_sep:end) = S_f(idx_sep:end);

    % 绘制频谱
    hold on;

    % 原始谱
    plot(freq, S_f, 'k-', 'LineWidth', 1.5, 'DisplayName', '原始谱');

    % 涌浪谱
    area(freq, S_swell, 'FaceColor', [0.3, 0.6, 0.9], 'FaceAlpha', 0.5, ...
         'EdgeColor', 'none', 'DisplayName', '涌浪');

    % 风浪谱
    area(freq, S_wind, 'FaceColor', [0.9, 0.4, 0.3], 'FaceAlpha', 0.5, ...
         'EdgeColor', 'none', 'DisplayName', '风浪');

    % 分割频率线
    yLimits = ylim;
    plot([f_sep, f_sep], yLimits, 'r--', 'LineWidth', 2, ...
         'DisplayName', sprintf('分割频率 (%.3f Hz)', f_sep));

    hold off;

    % 设置标签和标题
    xlabel('频率 (Hz)', 'FontSize', 12);
    ylabel('谱密度 (m^2/Hz)', 'FontSize', 12);
    title(sprintf('%s - 风涌浪分离', method_name), 'FontSize', 14);
    legend('Location', 'best');
    grid on;

    % 设置坐标轴
    xlim([min(freq), max(freq)]);

end
