function plotMethodsComparison(results, saveDir)
% plotMethodsComparison - 生成各方法对比的综合可视化图表
%
% 输入:
%   results - 结果结构体
%   saveDir - 保存目录（可选）

    if nargin < 2
        saveDir = '';
    end

    methods = fieldnames(results);
    nMethods = length(methods);
    colors = lines(nMethods);

    %% 图1: 时间序列对比
    fig1 = figure('Position', [100, 100, 1400, 900], 'Name', '时间序列对比');

    % 风浪有效波高
    subplot(3, 2, 1);
    hold on;
    for i = 1:nMethods
        methodName = methods{i};
        plot(results.(methodName).time, results.(methodName).Hs_wind, ...
             'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
    end
    hold off;
    xlabel('时间');
    ylabel('H_s (m)');
    title('风浪有效波高');
    legend('Location', 'best', 'FontSize', 8);
    grid on;

    % 涌浪有效波高
    subplot(3, 2, 2);
    hold on;
    for i = 1:nMethods
        methodName = methods{i};
        plot(results.(methodName).time, results.(methodName).Hs_swell, ...
             'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
    end
    hold off;
    xlabel('时间');
    ylabel('H_s (m)');
    title('涌浪有效波高');
    legend('Location', 'best', 'FontSize', 8);
    grid on;

    % 风浪周期
    subplot(3, 2, 3);
    hold on;
    for i = 1:nMethods
        methodName = methods{i};
        plot(results.(methodName).time, results.(methodName).Tp_wind, ...
             'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
    end
    hold off;
    xlabel('时间');
    ylabel('T_p (s)');
    title('风浪谱峰周期');
    legend('Location', 'best', 'FontSize', 8);
    grid on;

    % 涌浪周期
    subplot(3, 2, 4);
    hold on;
    for i = 1:nMethods
        methodName = methods{i};
        plot(results.(methodName).time, results.(methodName).Tp_swell, ...
             'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
    end
    hold off;
    xlabel('时间');
    ylabel('T_p (s)');
    title('涌浪谱峰周期');
    legend('Location', 'best', 'FontSize', 8);
    grid on;

    % 风浪能量占比
    subplot(3, 2, 5);
    hold on;
    for i = 1:nMethods
        methodName = methods{i};
        E_wind = results.(methodName).Hs_wind.^2;
        E_total = results.(methodName).Hs_wind.^2 + results.(methodName).Hs_swell.^2;
        ratio = E_wind ./ E_total * 100;
        plot(results.(methodName).time, ratio, ...
             'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
    end
    hold off;
    xlabel('时间');
    ylabel('百分比 (%)');
    title('风浪能量占比');
    legend('Location', 'best', 'FontSize', 8);
    grid on;
    ylim([0, 100]);

    % 分割频率（仅一维方法）
    subplot(3, 2, 6);
    hold on;
    for i = 1:nMethods
        methodName = methods{i};
        if isfield(results.(methodName), 'f_sep')
            plot(results.(methodName).time, results.(methodName).f_sep, ...
                 'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
        end
    end
    hold off;
    xlabel('时间');
    ylabel('频率 (Hz)');
    title('分割频率（一维方法）');
    legend('Location', 'best', 'FontSize', 8);
    grid on;

    if ~isempty(saveDir)
        saveas(fig1, fullfile(saveDir, 'time_series_comparison.png'));
        saveas(fig1, fullfile(saveDir, 'time_series_comparison.fig'));
    end

    %% 图2: 箱线图对比
    fig2 = figure('Position', [150, 150, 1400, 600], 'Name', '箱线图对比');

    % 风浪有效波高箱线图
    subplot(1, 4, 1);
    dataMatrix = zeros(length(results.(methods{1}).Hs_wind), nMethods);
    for i = 1:nMethods
        dataMatrix(:, i) = results.(methods{i}).Hs_wind;
    end
    boxplot(dataMatrix, 'Labels', methods, 'Colors', colors);
    ylabel('H_s (m)');
    title('风浪有效波高分布');
    xtickangle(45);
    grid on;

    % 涌浪有效波高箱线图
    subplot(1, 4, 2);
    dataMatrix = zeros(length(results.(methods{1}).Hs_swell), nMethods);
    for i = 1:nMethods
        dataMatrix(:, i) = results.(methods{i}).Hs_swell;
    end
    boxplot(dataMatrix, 'Labels', methods, 'Colors', colors);
    ylabel('H_s (m)');
    title('涌浪有效波高分布');
    xtickangle(45);
    grid on;

    % 风浪周期箱线图
    subplot(1, 4, 3);
    dataMatrix = zeros(length(results.(methods{1}).Tp_wind), nMethods);
    for i = 1:nMethods
        dataMatrix(:, i) = results.(methods{i}).Tp_wind;
    end
    boxplot(dataMatrix, 'Labels', methods, 'Colors', colors);
    ylabel('T_p (s)');
    title('风浪周期分布');
    xtickangle(45);
    grid on;

    % 涌浪周期箱线图
    subplot(1, 4, 4);
    dataMatrix = zeros(length(results.(methods{1}).Tp_swell), nMethods);
    for i = 1:nMethods
        dataMatrix(:, i) = results.(methods{i}).Tp_swell;
    end
    boxplot(dataMatrix, 'Labels', methods, 'Colors', colors);
    ylabel('T_p (s)');
    title('涌浪周期分布');
    xtickangle(45);
    grid on;

    if ~isempty(saveDir)
        saveas(fig2, fullfile(saveDir, 'boxplot_comparison.png'));
        saveas(fig2, fullfile(saveDir, 'boxplot_comparison.fig'));
    end

    %% 图3: 散点图矩阵
    fig3 = figure('Position', [200, 200, 1200, 1000], 'Name', '风浪-涌浪散点图对比');

    nRows = ceil(sqrt(nMethods));
    nCols = ceil(nMethods / nRows);

    for i = 1:nMethods
        methodName = methods{i};

        subplot(nRows, nCols, i);
        scatter(results.(methodName).Hs_wind, results.(methodName).Hs_swell, ...
                30, colors(i,:), 'filled', 'MarkerFaceAlpha', 0.6);
        xlabel('风浪 H_s (m)');
        ylabel('涌浪 H_s (m)');
        title(methodName, 'FontSize', 10);
        grid on;
        axis equal;

        % 添加1:1线
        hold on;
        maxVal = max([results.(methodName).Hs_wind; results.(methodName).Hs_swell]);
        plot([0, maxVal], [0, maxVal], 'k--', 'LineWidth', 1);
        hold off;

        xlim([0, maxVal*1.1]);
        ylim([0, maxVal*1.1]);
    end

    if ~isempty(saveDir)
        saveas(fig3, fullfile(saveDir, 'scatter_comparison.png'));
        saveas(fig3, fullfile(saveDir, 'scatter_comparison.fig'));
    end

    %% 图4: 相关性热图
    fig4 = figure('Position', [250, 250, 800, 700], 'Name', '方法间相关性');

    % 计算各方法风浪Hs的相关系数
    corrMatrix = zeros(nMethods, nMethods);
    for i = 1:nMethods
        for j = 1:nMethods
            data1 = results.(methods{i}).Hs_wind;
            data2 = results.(methods{j}).Hs_wind;

            % 移除NaN
            validIdx = ~isnan(data1) & ~isnan(data2);
            if sum(validIdx) > 1
                corrMatrix(i, j) = corr(data1(validIdx), data2(validIdx));
            else
                corrMatrix(i, j) = NaN;
            end
        end
    end

    % 绘制热图
    imagesc(corrMatrix);
    colorbar;
    colormap('jet');
    caxis([0.8, 1.0]);  % 通常相关性较高

    % 设置标签
    set(gca, 'XTick', 1:nMethods, 'XTickLabel', methods, 'XTickLabelRotation', 45);
    set(gca, 'YTick', 1:nMethods, 'YTickLabel', methods);
    title('风浪H_s - 方法间相关系数');

    % 添加数值标注
    for i = 1:nMethods
        for j = 1:nMethods
            if ~isnan(corrMatrix(i, j))
                text(j, i, sprintf('%.3f', corrMatrix(i, j)), ...
                     'HorizontalAlignment', 'center', ...
                     'Color', 'white', 'FontSize', 8, 'FontWeight', 'bold');
            end
        end
    end

    if ~isempty(saveDir)
        saveas(fig4, fullfile(saveDir, 'correlation_matrix.png'));
        saveas(fig4, fullfile(saveDir, 'correlation_matrix.fig'));
    end

    fprintf('所有对比图表已生成\n');

end
