classdef WaveSeparationController < handle
    % WaveSeparationController - 风涌浪分离主控制器
    %
    % 该类协调所有8种风涌浪分离方法的执行、结果管理和可视化

    properties
        waveData        % 波浪数据
        windData        % 测风数据
        syncedData      % 同步后的数据
        results         % 分离结果
        selectedMethods % 选中的方法
        currentRecord   % 当前记录索引
    end

    methods
        function obj = WaveSeparationController()
            % 构造函数
            obj.waveData = [];
            obj.windData = [];
            obj.syncedData = [];
            obj.results = struct();
            obj.selectedMethods = {};
            obj.currentRecord = 1;

            % 添加路径
            addpath(fullfile(pwd, 'algorithms'));
            addpath(fullfile(pwd, 'utils'));
        end

        %% 数据加载方法
        function [success, msg] = loadWave(obj, filename)
            % 加载波浪数据
            [obj.waveData, success, msg] = loadWaveData(filename);
            if success
                msg = sprintf('成功加载%d条波浪数据记录', obj.waveData.nRecords);
            end
        end

        function [success, msg] = loadWind(obj, filename)
            % 加载测风数据
            [obj.windData, success, msg] = loadWindData(filename);
            if success
                msg = sprintf('成功加载%d条测风数据记录', obj.windData.nRecords);
            end
        end

        function [success, msg] = synchronizeData(obj, maxTimeDiff)
            % 同步波浪和测风数据
            if nargin < 2
                maxTimeDiff = 15;
            end

            if isempty(obj.waveData) || isempty(obj.windData)
                success = false;
                msg = '请先加载波浪数据和测风数据';
                return;
            end

            [obj.syncedData, success, msg] = syncWaveWindData(obj.waveData, obj.windData, maxTimeDiff);
            if success
                msg = sprintf('数据同步完成，匹配率: %.1f%%', obj.syncedData.matchRate);
            end
        end

        %% 分离方法执行
        function [success, msg] = runSeparation(obj, methods, recordIndices)
            % 执行风涌浪分离
            % 输入:
            %   methods - cell数组，包含要执行的方法名
            %   recordIndices - 要处理的记录索引（可选，默认全部）

            if nargin < 3
                recordIndices = 1:length(obj.syncedData.time);
            end

            if isempty(obj.syncedData)
                success = false;
                msg = '请先同步数据';
                return;
            end

            obj.selectedMethods = methods;

            % 提取频率和方向向量
            [freq_energy, freq_dir, theta] = extractSpectrumVectors(obj.syncedData);

            % 初始化结果结构
            nRecords = length(recordIndices);

            % 对每个方法执行分离
            for m = 1:length(methods)
                methodName = methods{m};

                % 初始化该方法的结果
                obj.results.(methodName).time = obj.syncedData.time(recordIndices);
                obj.results.(methodName).Hs_wind = NaN(nRecords, 1);
                obj.results.(methodName).Tp_wind = NaN(nRecords, 1);
                obj.results.(methodName).Hs_swell = NaN(nRecords, 1);
                obj.results.(methodName).Tp_swell = NaN(nRecords, 1);
                obj.results.(methodName).f_sep = NaN(nRecords, 1);

                % 如果是二维谱方法，添加方向参数
                if strcmp(methodName, 'HansonPhillips') || strcmp(methodName, 'WWIII')
                    obj.results.(methodName).Dm_wind = NaN(nRecords, 1);
                    obj.results.(methodName).Dm_swell = NaN(nRecords, 1);
                end
            end

            % 处理每条记录
            for i = 1:nRecords
                idx = recordIndices(i);

                % 获取风速和风向
                U10 = obj.syncedData.windSpeed(idx);
                theta_wind = obj.syncedData.windDir(idx);

                % 获取能量谱
                if iscell(obj.syncedData.energySpectrum)
                    S_f = obj.syncedData.energySpectrum{idx};
                else
                    S_f = obj.syncedData.energySpectrum(idx, :)';
                end

                % 确保S_f是列向量且长度匹配
                if size(S_f, 2) > size(S_f, 1)
                    S_f = S_f';
                end

                % 如果长度不匹配，调整频率向量
                if length(S_f) ~= length(freq_energy)
                    freq_energy = linspace(obj.syncedData.energySpec_freq_start, ...
                                          obj.syncedData.energySpec_freq_end, ...
                                          length(S_f))';
                end

                % 执行一维谱方法
                for m = 1:length(methods)
                    methodName = methods{m};

                    try
                        switch methodName
                            case 'PM'
                                [f_sep, Hs_w, Tp_w, Hs_s, Tp_s] = ...
                                    PM_method(freq_energy, S_f, U10);

                            case 'WH'
                                [f_sep, Hs_w, Tp_w, Hs_s, Tp_s] = ...
                                    WH_method(freq_energy, S_f, U10);

                            case 'WH_Improved'
                                [f_sep, Hs_w, Tp_w, Hs_s, Tp_s] = ...
                                    WH_improved_method(freq_energy, S_f, U10);

                            case 'JP'
                                [f_sep, Hs_w, Tp_w, Hs_s, Tp_s] = ...
                                    JP_method(freq_energy, S_f, U10, theta_wind);

                            case 'BimodalSpectrum'
                                [f_sep, Hs_w, Tp_w, Hs_s, Tp_s] = ...
                                    BimodalSpectrum_method(freq_energy, S_f);

                            case 'Lin'
                                [f_sep, Hs_w, Tp_w, Hs_s, Tp_s] = ...
                                    Lin_method(freq_energy, S_f, U10);

                            case 'HansonPhillips'
                                % 二维谱方法
                                if iscell(obj.syncedData.dirSpectrum)
                                    S_2D = obj.syncedData.dirSpectrum{idx};
                                else
                                    S_2D = squeeze(obj.syncedData.dirSpectrum(idx, :, :));
                                end

                                if ~isempty(S_2D)
                                    [Hs_w, Tp_w, Dm_w, Hs_s, Tp_s, Dm_s] = ...
                                        HansonPhillips_method(freq_dir, theta, S_2D, U10, theta_wind);

                                    obj.results.(methodName).Dm_wind(i) = Dm_w;
                                    obj.results.(methodName).Dm_swell(i) = Dm_s;
                                    f_sep = NaN; % 二维方法不使用单一分割频率
                                else
                                    continue;
                                end

                            case 'WWIII'
                                % 二维谱方法
                                if iscell(obj.syncedData.dirSpectrum)
                                    S_2D = obj.syncedData.dirSpectrum{idx};
                                else
                                    S_2D = squeeze(obj.syncedData.dirSpectrum(idx, :, :));
                                end

                                if ~isempty(S_2D)
                                    [Hs_w, Tp_w, Dm_w, Hs_s, Tp_s, Dm_s] = ...
                                        WWIII_method(freq_dir, theta, S_2D, U10, theta_wind);

                                    obj.results.(methodName).Dm_wind(i) = Dm_w;
                                    obj.results.(methodName).Dm_swell(i) = Dm_s;
                                    f_sep = NaN;
                                else
                                    continue;
                                end

                            otherwise
                                warning('未知方法: %s', methodName);
                                continue;
                        end

                        % 保存结果
                        obj.results.(methodName).Hs_wind(i) = Hs_w;
                        obj.results.(methodName).Tp_wind(i) = Tp_w;
                        obj.results.(methodName).Hs_swell(i) = Hs_s;
                        obj.results.(methodName).Tp_swell(i) = Tp_s;
                        obj.results.(methodName).f_sep(i) = f_sep;

                    catch ME
                        warning('处理记录%d时出错 (方法: %s): %s', idx, methodName, ME.message);
                    end
                end

                % 显示进度
                if mod(i, 100) == 0
                    fprintf('已处理 %d/%d 条记录\n', i, nRecords);
                end
            end

            success = true;
            msg = sprintf('成功处理%d条记录，使用%d种方法', nRecords, length(methods));
        end

        %% 结果导出
        function [success, msg] = exportResults(obj, filename, format)
            % 导出结果
            if nargin < 3
                format = 'both';
            end

            if isempty(obj.results)
                success = false;
                msg = '没有可导出的结果';
                return;
            end

            [success, msg] = exportResults(obj.results, filename, format);
        end

        %% 获取方法列表
        function methodList = getAvailableMethods(obj)
            % 返回可用的方法列表
            methodList = {
                'PM', 'PM法 (Earle, 1984)';
                'WH', 'WH法 (Wang & Hwang, 2001)';
                'WH_Improved', '改进WH法 (Hwang et al., 2012)';
                'JP', 'JP法 (Portilla et al., 2009)';
                'BimodalSpectrum', '双峰谱法 (朱绍华等, 2017)';
                'Lin', '林伊楠等改进法 (2019)';
                'HansonPhillips', 'Hanson-Phillips法 (2001)';
                'WWIII', 'WAVEWATCH III法'
            };
        end

        %% 获取结果统计
        function stats = getResultStatistics(obj)
            % 计算结果统计信息
            stats = struct();

            if isempty(obj.results)
                return;
            end

            methods = fieldnames(obj.results);

            for i = 1:length(methods)
                methodName = methods{i};
                methodData = obj.results.(methodName);

                % 计算统计量
                stats.(methodName).Hs_wind_mean = nanmean(methodData.Hs_wind);
                stats.(methodName).Hs_wind_std = nanstd(methodData.Hs_wind);
                stats.(methodName).Hs_swell_mean = nanmean(methodData.Hs_swell);
                stats.(methodName).Hs_swell_std = nanstd(methodData.Hs_swell);
                stats.(methodName).Tp_wind_mean = nanmean(methodData.Tp_wind);
                stats.(methodName).Tp_swell_mean = nanmean(methodData.Tp_swell);

                % 风浪/涌浪能量比
                E_wind = methodData.Hs_wind.^2;
                E_swell = methodData.Hs_swell.^2;
                stats.(methodName).energy_ratio = nanmean(E_wind ./ (E_wind + E_swell));
            end
        end
    end
end
