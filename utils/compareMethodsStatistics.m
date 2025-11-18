function comparisonTable = compareMethodsStatistics(results)
% compareMethodsStatistics - 生成各方法的统计对比表
%
% 输入:
%   results - 结果结构体（包含所有方法的结果）
%
% 输出:
%   comparisonTable - 对比表格

    methods = fieldnames(results);
    nMethods = length(methods);

    % 初始化数据
    methodNames = cell(nMethods, 1);
    Hs_wind_mean = zeros(nMethods, 1);
    Hs_wind_std = zeros(nMethods, 1);
    Hs_swell_mean = zeros(nMethods, 1);
    Hs_swell_std = zeros(nMethods, 1);
    Tp_wind_mean = zeros(nMethods, 1);
    Tp_swell_mean = zeros(nMethods, 1);
    energyRatio = zeros(nMethods, 1);

    % 计算统计量
    for i = 1:nMethods
        methodName = methods{i};
        methodData = results.(methodName);

        methodNames{i} = methodName;
        Hs_wind_mean(i) = nanmean(methodData.Hs_wind);
        Hs_wind_std(i) = nanstd(methodData.Hs_wind);
        Hs_swell_mean(i) = nanmean(methodData.Hs_swell);
        Hs_swell_std(i) = nanstd(methodData.Hs_swell);
        Tp_wind_mean(i) = nanmean(methodData.Tp_wind);
        Tp_swell_mean(i) = nanmean(methodData.Tp_swell);

        % 风浪/总能量比
        E_wind = methodData.Hs_wind.^2;
        E_swell = methodData.Hs_swell.^2;
        energyRatio(i) = nanmean(E_wind ./ (E_wind + E_swell)) * 100;
    end

    % 创建表格
    comparisonTable = table(methodNames, ...
                           Hs_wind_mean, Hs_wind_std, ...
                           Hs_swell_mean, Hs_swell_std, ...
                           Tp_wind_mean, Tp_swell_mean, ...
                           energyRatio, ...
                           'VariableNames', ...
                           {'Method', 'Hs_wind_mean', 'Hs_wind_std', ...
                            'Hs_swell_mean', 'Hs_swell_std', ...
                            'Tp_wind_mean', 'Tp_swell_mean', ...
                            'EnergyRatio_percent'});

end
