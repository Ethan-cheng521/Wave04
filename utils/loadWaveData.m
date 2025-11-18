function [waveData, success, errorMsg] = loadWaveData(filename)
% loadWaveData - 加载波浪数据文件 (waveTble.mat)
%
% 输入:
%   filename - MAT文件路径
%
% 输出:
%   waveData - 包含波浪数据的结构体
%   success  - 是否成功加载 (true/false)
%   errorMsg - 错误信息（如果失败）
%
% 数据格式:
%   waveTble.mat包含table格式的数据
%   第1列: datetime - 日期时间
%   第2-11列: 波浪参数
%     'hmax'    - 最大波高
%     'tmax'    - 谱峰周期Tp
%     'h10'     - 十分之一波高
%     't10'     - 十分之一波周期
%     'h3'      - 三分之一波高 (有效波高Hs)
%     't3'      - 三分之一波周期
%     'ha'      - 平均波高
%     'ta'      - 平均波周期
%     'Corpoint'- 波数
%     'Dmain'   - 主波向
%   第12列: dirSpectrum - 方向谱数据 (100×72或99×72矩阵)
%   第13列: energySpectrum - 能量谱数据 (300×1向量)

    success = false;
    errorMsg = '';
    waveData = struct();

    try
        % 检查文件是否存在
        if ~exist(filename, 'file')
            errorMsg = sprintf('文件不存在: %s', filename);
            return;
        end

        % 加载MAT文件
        loaded = load(filename);

        % 获取变量名
        varNames = fieldnames(loaded);

        if isempty(varNames)
            errorMsg = '文件为空，没有找到数据';
            return;
        end

        % 假设第一个变量是table
        tableName = varNames{1};
        dataTable = loaded.(tableName);

        % 验证是否为table
        if ~istable(dataTable)
            errorMsg = '数据格式错误，期望table格式';
            return;
        end

        % 提取数据
        colNames = dataTable.Properties.VariableNames;

        % 提取时间列（第1列）
        if width(dataTable) < 1
            errorMsg = '数据表列数不足';
            return;
        end

        waveData.time = dataTable{:, 1};
        if ~isdatetime(waveData.time)
            % 尝试转换
            try
                waveData.time = datetime(waveData.time);
            catch
                errorMsg = '时间列格式错误';
                return;
            end
        end

        % 提取波浪参数（第2-11列）
        paramNames = {'hmax', 'tmax', 'h10', 't10', 'h3', 't3', 'ha', 'ta', 'Corpoint', 'Dmain'};
        expectedCols = length(paramNames) + 3; % 1(time) + 10(params) + 2(spectra)

        if width(dataTable) < expectedCols
            % 尝试根据列名匹配
            for i = 1:length(paramNames)
                colIdx = find(strcmpi(colNames, paramNames{i}), 1);
                if ~isempty(colIdx)
                    waveData.(paramNames{i}) = dataTable{:, colIdx};
                else
                    waveData.(paramNames{i}) = NaN(height(dataTable), 1);
                end
            end
        else
            % 按位置提取
            for i = 1:length(paramNames)
                waveData.(paramNames{i}) = dataTable{:, i+1};
            end
        end

        % 提取方向谱数据（第12列）
        dirSpecCol = find(strcmpi(colNames, 'dirSpectrum') | strcmpi(colNames, 'dirspectrum'), 1);
        if isempty(dirSpecCol)
            dirSpecCol = min(12, width(dataTable));
        end

        if dirSpecCol <= width(dataTable)
            waveData.dirSpectrum = dataTable{:, dirSpecCol};
        else
            waveData.dirSpectrum = cell(height(dataTable), 1);
        end

        % 提取能量谱数据（第13列）
        energySpecCol = find(strcmpi(colNames, 'energySpectrum') | strcmpi(colNames, 'energyspectrum'), 1);
        if isempty(energySpecCol)
            energySpecCol = min(13, width(dataTable));
        end

        if energySpecCol <= width(dataTable)
            waveData.energySpectrum = dataTable{:, energySpecCol};
        else
            waveData.energySpectrum = cell(height(dataTable), 1);
        end

        % 设置频率信息
        % 方向谱: 100×72或99×72, 频率0.041-0.627Hz
        waveData.dirSpec_freq_start = 0.041;
        waveData.dirSpec_freq_end = 0.627;

        % 能量谱: 300列, 频率0.041-0.627Hz, df=0.002Hz
        waveData.energySpec_freq_start = 0.041;
        waveData.energySpec_freq_end = 0.627;
        waveData.energySpec_df = 0.002;

        % 方向数据: 72个方向 (0-355度，间隔5度)
        waveData.directions = 0:5:355;

        % 记录数据行数
        waveData.nRecords = height(dataTable);

        success = true;

    catch ME
        errorMsg = sprintf('加载数据时出错: %s', ME.message);
    end

end
