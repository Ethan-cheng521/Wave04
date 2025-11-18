%% 风涌浪分离系统 - 示例使用脚本
% 该脚本演示如何使用WaveSeparationController进行风涌浪分离分析

%% 清理环境
clear; clc; close all;

%% 1. 创建控制器
controller = WaveSeparationController();

%% 2. 加载数据
fprintf('=== 步骤1: 加载数据 ===\n');

% 加载波浪数据
waveFile = 'test_data/waveTble.mat';  % 请修改为实际文件路径
if exist(waveFile, 'file')
    [success, msg] = controller.loadWave(waveFile);
    fprintf('波浪数据: %s\n', msg);
else
    fprintf('警告: 波浪数据文件不存在: %s\n', waveFile);
    fprintf('请将waveTble.mat放入test_data文件夹\n');
end

% 加载测风数据
windFile = 'test_data/广西W2同步测风（2024.1-2024.11）.xls';  % 请修改为实际文件路径
if exist(windFile, 'file')
    [success, msg] = controller.loadWind(windFile);
    fprintf('测风数据: %s\n', msg);
else
    fprintf('警告: 测风数据文件不存在: %s\n', windFile);
    fprintf('请将测风数据文件放入test_data文件夹\n');
end

%% 3. 同步数据
fprintf('\n=== 步骤2: 同步数据 ===\n');
if ~isempty(controller.waveData) && ~isempty(controller.windData)
    [success, msg] = controller.synchronizeData(15);  % 15分钟时间窗口
    fprintf('%s\n', msg);
else
    fprintf('跳过同步步骤（数据未加载）\n');
    return;
end

%% 4. 执行风涌浪分离
fprintf('\n=== 步骤3: 执行风涌浪分离 ===\n');

% 选择要使用的方法
selectedMethods = {
    'PM',              % PM法
    'WH',              % WH法
    'WH_Improved',     % 改进WH法
    'JP',              % JP法
    'BimodalSpectrum', % 双峰谱法
    'Lin'              % 林伊楠方法
    % 'HansonPhillips',  % 需要方向谱数据
    % 'WWIII'            % 需要方向谱数据
};

% 选择要处理的记录（示例：处理前100条）
nRecords = min(100, length(controller.syncedData.time));
recordIndices = 1:nRecords;

fprintf('执行分离分析...\n');
[success, msg] = controller.runSeparation(selectedMethods, recordIndices);
fprintf('%s\n', msg);

%% 5. 显示结果统计
fprintf('\n=== 步骤4: 结果统计 ===\n');
stats = controller.getResultStatistics();

fprintf('\n各方法统计结果:\n');
fprintf('%-20s | %10s | %10s | %10s | %10s\n', ...
        '方法', '风浪Hs均值', '涌浪Hs均值', '风浪Tp均值', '涌浪Tp均值');
fprintf('%s\n', repmat('-', 1, 80));

for i = 1:length(selectedMethods)
    methodName = selectedMethods{i};
    if isfield(stats, methodName)
        fprintf('%-20s | %10.3f | %10.3f | %10.3f | %10.3f\n', ...
                methodName, ...
                stats.(methodName).Hs_wind_mean, ...
                stats.(methodName).Hs_swell_mean, ...
                stats.(methodName).Tp_wind_mean, ...
                stats.(methodName).Tp_swell_mean);
    end
end

%% 6. 可视化结果
fprintf('\n=== 步骤5: 生成可视化图表 ===\n');

% 创建时间序列对比图
figure('Position', [100, 100, 1400, 800]);

% 风浪有效波高对比
subplot(2, 2, 1);
hold on;
colors = lines(length(selectedMethods));
for i = 1:length(selectedMethods)
    methodName = selectedMethods{i};
    plot(controller.results.(methodName).time, ...
         controller.results.(methodName).Hs_wind, ...
         'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
end
hold off;
xlabel('时间');
ylabel('风浪有效波高 (m)');
title('风浪有效波高 - 各方法对比');
legend('Location', 'best');
grid on;

% 涌浪有效波高对比
subplot(2, 2, 2);
hold on;
for i = 1:length(selectedMethods)
    methodName = selectedMethods{i};
    plot(controller.results.(methodName).time, ...
         controller.results.(methodName).Hs_swell, ...
         'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
end
hold off;
xlabel('时间');
ylabel('涌浪有效波高 (m)');
title('涌浪有效波高 - 各方法对比');
legend('Location', 'best');
grid on;

% 风浪周期对比
subplot(2, 2, 3);
hold on;
for i = 1:length(selectedMethods)
    methodName = selectedMethods{i};
    plot(controller.results.(methodName).time, ...
         controller.results.(methodName).Tp_wind, ...
         'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
end
hold off;
xlabel('时间');
ylabel('风浪谱峰周期 (s)');
title('风浪谱峰周期 - 各方法对比');
legend('Location', 'best');
grid on;

% 涌浪周期对比
subplot(2, 2, 4);
hold on;
for i = 1:length(selectedMethods)
    methodName = selectedMethods{i};
    plot(controller.results.(methodName).time, ...
         controller.results.(methodName).Tp_swell, ...
         'Color', colors(i,:), 'LineWidth', 1.5, 'DisplayName', methodName);
end
hold off;
xlabel('时间');
ylabel('涌浪谱峰周期 (s)');
title('涌浪谱峰周期 - 各方法对比');
legend('Location', 'best');
grid on;

% 保存图片
saveas(gcf, 'results/time_series_comparison.png');
fprintf('时间序列对比图已保存\n');

% 散点图对比
figure('Position', [100, 100, 1200, 800]);

for i = 1:length(selectedMethods)
    methodName = selectedMethods{i};

    subplot(2, 3, i);
    scatter(controller.results.(methodName).Hs_wind, ...
            controller.results.(methodName).Hs_swell, ...
            30, colors(i,:), 'filled', 'MarkerFaceAlpha', 0.6);
    xlabel('风浪 H_s (m)');
    ylabel('涌浪 H_s (m)');
    title(sprintf('%s方法', methodName));
    grid on;
    axis equal;
    xlim([0, max(controller.results.(methodName).Hs_wind)*1.1]);
    ylim([0, max(controller.results.(methodName).Hs_swell)*1.1]);
end

saveas(gcf, 'results/scatter_comparison.png');
fprintf('散点图对比已保存\n');

%% 7. 导出结果
fprintf('\n=== 步骤6: 导出结果 ===\n');
[success, msg] = controller.exportResults('results/separation_results', 'both');
fprintf('%s\n', msg);

fprintf('\n=== 分析完成 ===\n');
fprintf('结果文件保存在 results/ 文件夹中\n');
