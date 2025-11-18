function [freq_energy, freq_dir, theta] = extractSpectrumVectors(waveData)
% extractSpectrumVectors - 从波浪数据中提取频率和方向向量
%
% 输入:
%   waveData - 波浪数据结构体
%
% 输出:
%   freq_energy - 能量谱频率向量 (Hz)
%   freq_dir    - 方向谱频率向量 (Hz)
%   theta       - 方向向量 (度)

    % 能量谱频率向量
    % 300点，0.041-0.627Hz，df=0.002Hz
    freq_start = waveData.energySpec_freq_start;
    freq_end = waveData.energySpec_freq_end;
    df = waveData.energySpec_df;

    % 生成频率向量
    nFreq_energy = round((freq_end - freq_start) / df) + 1;
    freq_energy = linspace(freq_start, freq_end, nFreq_energy)';

    % 如果实际数据是300点，确保一致
    if nFreq_energy ~= 300
        freq_energy = linspace(freq_start, freq_end, 300)';
    end

    % 方向谱频率向量
    % 从第一个有效的方向谱数据中获取维度
    if iscell(waveData.dirSpectrum)
        % 找到第一个非空的方向谱
        validIdx = find(~cellfun(@isempty, waveData.dirSpectrum), 1);
        if ~isempty(validIdx)
            dirSpec = waveData.dirSpectrum{validIdx};
            if ~isempty(dirSpec)
                [nFreq_dir, nDir] = size(dirSpec);
            else
                nFreq_dir = 100;
                nDir = 72;
            end
        else
            nFreq_dir = 100;
            nDir = 72;
        end
    else
        % 如果是矩阵数组
        if ~isempty(waveData.dirSpectrum)
            [nFreq_dir, nDir] = size(waveData.dirSpectrum);
        else
            nFreq_dir = 100;
            nDir = 72;
        end
    end

    % 方向谱频率：0.041-0.627Hz，100或99个点
    freq_start_dir = waveData.dirSpec_freq_start;
    freq_end_dir = waveData.dirSpec_freq_end;

    freq_dir = linspace(freq_start_dir, freq_end_dir, nFreq_dir)';

    % 方向向量：72个方向，0-355度，间隔5度
    if isfield(waveData, 'directions')
        theta = waveData.directions';
    else
        theta = (0:5:355)';
    end

    % 确保方向数匹配
    if length(theta) ~= nDir
        theta = linspace(0, 360 * (nDir-1)/nDir, nDir)';
    end

end
