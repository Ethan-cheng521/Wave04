function [windData, success, errorMsg] = loadWindData(filename)
% loadWindData - 加载测风数据文件 (Excel格式)
%
% 输入:
%   filename - Excel文件路径
%
% 输出:
%   windData - 包含测风数据的结构体
%   success  - 是否成功加载 (true/false)
%   errorMsg - 错误信息（如果失败）
%
% 数据格式:
%   第1列: datetime - 日期时间
%   第2列: windSpeed - 风速 (m/s)
%   第3列: windDir - 风向 (度)
%   第4列: maxSpeed - 最大风速
%   第5列: maxDir - 最大值风向
%   第6列: maxTime - 最大值时间
%   第7列: extremeSpeed - 极大风速
%   第8列: extremeDir - 极大值风向
%   第9列: extremeTime - 极大值时间

    success = false;
    errorMsg = '';
    windData = struct();

    try
        % 检查文件是否存在
        if ~exist(filename, 'file')
            errorMsg = sprintf('文件不存在: %s', filename);
            return;
        end

        % 加载Excel文件
        [~, ~, ext] = fileparts(filename);

        if strcmpi(ext, '.xls') || strcmpi(ext, '.xlsx')
            % 读取Excel文件
            try
                dataTable = readtable(filename, 'VariableNamingRule', 'preserve');
            catch
                % 如果失败，尝试基本读取
                dataTable = readtable(filename);
            end
        else
            errorMsg = '不支持的文件格式，请使用Excel文件 (.xls或.xlsx)';
            return;
        end

        % 验证数据
        if height(dataTable) == 0
            errorMsg = 'Excel文件为空';
            return;
        end

        % 获取列名
        colNames = dataTable.Properties.VariableNames;

        % 提取时间列（第1列）
        windData.time = dataTable{:, 1};
        if ~isdatetime(windData.time)
            try
                windData.time = datetime(windData.time);
            catch
                errorMsg = '时间列格式错误';
                return;
            end
        end

        % 提取风速（第2列）
        windSpeedCol = find(contains(lower(colNames), 'speed') & ...
                           ~contains(lower(colNames), 'max') & ...
                           ~contains(lower(colNames), 'extreme'), 1);
        if isempty(windSpeedCol)
            windSpeedCol = 2;
        end

        if windSpeedCol <= width(dataTable)
            windData.windSpeed = dataTable{:, windSpeedCol};
        else
            windData.windSpeed = NaN(height(dataTable), 1);
        end

        % 提取风向（第3列）
        windDirCol = find(contains(lower(colNames), 'dir') & ...
                         ~contains(lower(colNames), 'max') & ...
                         ~contains(lower(colNames), 'extreme'), 1);
        if isempty(windDirCol)
            windDirCol = 3;
        end

        if windDirCol <= width(dataTable)
            windData.windDir = dataTable{:, windDirCol};
        else
            windData.windDir = NaN(height(dataTable), 1);
        end

        % 提取最大风速（第4列，可选）
        if width(dataTable) >= 4
            maxSpeedCol = find(contains(lower(colNames), 'max') & ...
                              contains(lower(colNames), 'speed'), 1);
            if ~isempty(maxSpeedCol)
                windData.maxSpeed = dataTable{:, maxSpeedCol};
            else
                windData.maxSpeed = NaN(height(dataTable), 1);
            end
        else
            windData.maxSpeed = NaN(height(dataTable), 1);
        end

        % 提取最大风向（第5列，可选）
        if width(dataTable) >= 5
            maxDirCol = find(contains(lower(colNames), 'max') & ...
                            contains(lower(colNames), 'dir'), 1);
            if ~isempty(maxDirCol)
                windData.maxDir = dataTable{:, maxDirCol};
            else
                windData.maxDir = NaN(height(dataTable), 1);
            end
        else
            windData.maxDir = NaN(height(dataTable), 1);
        end

        % 记录数据行数
        windData.nRecords = height(dataTable);

        % 数据质量检查
        % 移除无效数据
        validIdx = ~isnan(windData.windSpeed) & windData.windSpeed >= 0;
        if sum(validIdx) < height(dataTable) * 0.5
            warning('超过50%%的风速数据无效或缺失');
        end

        success = true;

    catch ME
        errorMsg = sprintf('加载测风数据时出错: %s', ME.message);
    end

end
