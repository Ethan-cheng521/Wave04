function [success, errorMsg] = exportResults(results, filename, format)
% exportResults - 导出风涌浪分离结果
%
% 输入:
%   results  - 结果结构体
%   filename - 输出文件名
%   format   - 输出格式 ('excel', 'mat', 'both')
%
% 输出:
%   success  - 是否成功导出
%   errorMsg - 错误信息（如果失败）

    if nargin < 3
        format = 'both';
    end

    success = false;
    errorMsg = '';

    try
        % 移除文件扩展名
        [filepath, name, ~] = fileparts(filename);
        if isempty(filepath)
            filepath = '.';
        end

        % 导出Excel格式
        if strcmpi(format, 'excel') || strcmpi(format, 'both')
            excelFile = fullfile(filepath, [name, '.xlsx']);

            % 准备数据表
            % 提取各个方法的结果
            methods = fieldnames(results);

            % 创建主结果表
            nRecords = length(results.(methods{1}).time);

            % 时间列
            resultTable = table(results.(methods{1}).time, ...
                               'VariableNames', {'Time'});

            % 对每个方法，添加结果列
            for i = 1:length(methods)
                methodName = methods{i};
                methodData = results.(methodName);

                % 添加风浪和涌浪参数
                if isfield(methodData, 'Hs_wind')
                    varName_Hs_wind = sprintf('%s_Hs_wind', methodName);
                    varName_Tp_wind = sprintf('%s_Tp_wind', methodName);
                    varName_Hs_swell = sprintf('%s_Hs_swell', methodName);
                    varName_Tp_swell = sprintf('%s_Tp_swell', methodName);

                    resultTable.(varName_Hs_wind) = methodData.Hs_wind;
                    resultTable.(varName_Tp_wind) = methodData.Tp_wind;
                    resultTable.(varName_Hs_swell) = methodData.Hs_swell;
                    resultTable.(varName_Tp_swell) = methodData.Tp_swell;

                    % 如果有方向信息
                    if isfield(methodData, 'Dm_wind')
                        varName_Dm_wind = sprintf('%s_Dm_wind', methodName);
                        varName_Dm_swell = sprintf('%s_Dm_swell', methodName);
                        resultTable.(varName_Dm_wind) = methodData.Dm_wind;
                        resultTable.(varName_Dm_swell) = methodData.Dm_swell;
                    end
                end
            end

            % 写入Excel
            writetable(resultTable, excelFile, 'Sheet', 'Results');

            fprintf('结果已导出到Excel: %s\n', excelFile);
        end

        % 导出MAT格式
        if strcmpi(format, 'mat') || strcmpi(format, 'both')
            matFile = fullfile(filepath, [name, '.mat']);

            % 保存完整结构体
            save(matFile, 'results', '-v7.3');

            fprintf('结果已导出到MAT文件: %s\n', matFile);
        end

        success = true;

    catch ME
        errorMsg = sprintf('导出结果时出错: %s', ME.message);
    end

end
