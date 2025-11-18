function [syncedData, success, errorMsg] = syncWaveWindData(waveData, windData, maxTimeDiff)
% syncWaveWindData - 同步波浪数据和测风数据
%
% 输入:
%   waveData    - 波浪数据结构体（来自loadWaveData）
%   windData    - 测风数据结构体（来自loadWindData）
%   maxTimeDiff - 最大时间差（分钟），默认15分钟
%
% 输出:
%   syncedData - 同步后的数据结构体
%   success    - 是否成功同步 (true/false)
%   errorMsg   - 错误信息（如果失败）

    if nargin < 3
        maxTimeDiff = 15; % 默认最大时间差15分钟
    end

    success = false;
    errorMsg = '';
    syncedData = struct();

    try
        % 验证输入
        if isempty(waveData) || isempty(windData)
            errorMsg = '波浪数据或测风数据为空';
            return;
        end

        if ~isfield(waveData, 'time') || ~isfield(windData, 'time')
            errorMsg = '数据缺少时间字段';
            return;
        end

        % 初始化同步数据
        nWave = length(waveData.time);
        syncedData.time = waveData.time;

        % 复制波浪数据
        syncedData.hmax = waveData.hmax;
        syncedData.tmax = waveData.tmax;
        syncedData.h10 = waveData.h10;
        syncedData.t10 = waveData.t10;
        syncedData.h3 = waveData.h3;
        syncedData.t3 = waveData.t3;
        syncedData.ha = waveData.ha;
        syncedData.ta = waveData.ta;
        syncedData.Corpoint = waveData.Corpoint;
        syncedData.Dmain = waveData.Dmain;
        syncedData.dirSpectrum = waveData.dirSpectrum;
        syncedData.energySpectrum = waveData.energySpectrum;

        % 复制频率和方向信息
        syncedData.dirSpec_freq_start = waveData.dirSpec_freq_start;
        syncedData.dirSpec_freq_end = waveData.dirSpec_freq_end;
        syncedData.energySpec_freq_start = waveData.energySpec_freq_start;
        syncedData.energySpec_freq_end = waveData.energySpec_freq_end;
        syncedData.energySpec_df = waveData.energySpec_df;
        syncedData.directions = waveData.directions;

        % 初始化风速和风向数组
        syncedData.windSpeed = NaN(nWave, 1);
        syncedData.windDir = NaN(nWave, 1);
        syncedData.timeDiff = NaN(nWave, 1);  % 记录时间差（分钟）

        % 对每个波浪数据点，找到最近的风数据
        for i = 1:nWave
            waveTime = waveData.time(i);

            % 计算与所有风数据的时间差（分钟）
            timeDiffs = abs(minutes(windData.time - waveTime));

            % 找到最小时间差
            [minDiff, minIdx] = min(timeDiffs);

            % 如果时间差在允许范围内，匹配数据
            if minDiff <= maxTimeDiff
                syncedData.windSpeed(i) = windData.windSpeed(minIdx);
                syncedData.windDir(i) = windData.windDir(minIdx);
                syncedData.timeDiff(i) = minDiff;
            end
        end

        % 统计同步情况
        matchedCount = sum(~isnan(syncedData.windSpeed));
        matchRate = matchedCount / nWave * 100;

        syncedData.matchedCount = matchedCount;
        syncedData.totalCount = nWave;
        syncedData.matchRate = matchRate;

        fprintf('数据同步完成:\n');
        fprintf('  波浪数据记录数: %d\n', nWave);
        fprintf('  成功匹配: %d (%.1f%%)\n', matchedCount, matchRate);
        fprintf('  未匹配: %d\n', nWave - matchedCount);
        fprintf('  平均时间差: %.2f 分钟\n', nanmean(syncedData.timeDiff));

        if matchRate < 50
            warning('匹配率低于50%%，请检查时间范围是否一致');
        end

        success = true;

    catch ME
        errorMsg = sprintf('同步数据时出错: %s', ME.message);
    end

end
