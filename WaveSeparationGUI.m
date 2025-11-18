function WaveSeparationGUI()
% WaveSeparationGUI - 风涌浪分离系统图形界面
% 这是一个简化的GUI实现，使用传统MATLAB界面
% 完整的App Designer版本请参考 docs/AppDesignerGuide.md

    % 创建主窗口
    fig = figure('Name', '风涌浪分离系统', ...
                 'NumberTitle', 'off', ...
                 'Position', [100, 100, 1200, 700], ...
                 'MenuBar', 'none', ...
                 'ToolBar', 'figure', ...
                 'Resize', 'on');

    % 创建控制器
    controller = WaveSeparationController();

    % UI组件句柄
    handles = struct();

    % === 左侧控制面板 ===
    panelControl = uipanel('Parent', fig, ...
                          'Title', '控制面板', ...
                          'Position', [0.01, 0.01, 0.25, 0.98]);

    % 数据加载区域
    yPos = 0.90;
    uicontrol('Parent', panelControl, 'Style', 'text', ...
             'String', '1. 加载数据', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.04], ...
             'FontWeight', 'bold', 'HorizontalAlignment', 'left');

    yPos = yPos - 0.06;
    uicontrol('Parent', panelControl, 'Style', 'pushbutton', ...
             'String', '加载波浪数据 (MAT)', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.05], ...
             'Callback', @loadWaveCallback);

    yPos = yPos - 0.06;
    uicontrol('Parent', panelControl, 'Style', 'pushbutton', ...
             'String', '加载测风数据 (Excel)', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.05], ...
             'Callback', @loadWindCallback);

    yPos = yPos - 0.06;
    uicontrol('Parent', panelControl, 'Style', 'pushbutton', ...
             'String', '同步数据', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.05], ...
             'Callback', @syncDataCallback);

    % 方法选择区域
    yPos = yPos - 0.10;
    uicontrol('Parent', panelControl, 'Style', 'text', ...
             'String', '2. 选择分离方法', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.04], ...
             'FontWeight', 'bold', 'HorizontalAlignment', 'left');

    methodList = controller.getAvailableMethods();

    yPos = yPos - 0.25;
    handles.methodListbox = uicontrol('Parent', panelControl, ...
                                     'Style', 'listbox', ...
                                     'String', methodList(:, 2), ...
                                     'Units', 'normalized', ...
                                     'Position', [0.05, yPos, 0.9, 0.25], ...
                                     'Max', 10, 'Min', 0);

    % 执行分析
    yPos = yPos - 0.08;
    uicontrol('Parent', panelControl, 'Style', 'pushbutton', ...
             'String', '执行分离分析', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.06], ...
             'FontSize', 11, ...
             'FontWeight', 'bold', ...
             'BackgroundColor', [0.2, 0.6, 0.2], ...
             'ForegroundColor', 'white', ...
             'Callback', @runSeparationCallback);

    % 可视化选项
    yPos = yPos - 0.08;
    uicontrol('Parent', panelControl, 'Style', 'text', ...
             'String', '3. 可视化与导出', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.04], ...
             'FontWeight', 'bold', 'HorizontalAlignment', 'left');

    yPos = yPos - 0.06;
    uicontrol('Parent', panelControl, 'Style', 'pushbutton', ...
             'String', '生成对比图表', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.05], ...
             'Callback', @plotComparisonCallback);

    yPos = yPos - 0.06;
    uicontrol('Parent', panelControl, 'Style', 'pushbutton', ...
             'String', '导出结果 (Excel+MAT)', ...
             'Units', 'normalized', ...
             'Position', [0.05, yPos, 0.9, 0.05], ...
             'Callback', @exportResultsCallback);

    % 状态显示
    yPos = 0.05;
    handles.statusText = uicontrol('Parent', panelControl, ...
                                  'Style', 'text', ...
                                  'String', '就绪', ...
                                  'Units', 'normalized', ...
                                  'Position', [0.05, yPos, 0.9, 0.08], ...
                                  'BackgroundColor', [0.95, 0.95, 0.95], ...
                                  'HorizontalAlignment', 'left', ...
                                  'FontSize', 9);

    % === 右侧显示区域 ===
    panelDisplay = uipanel('Parent', fig, ...
                          'Title', '结果显示', ...
                          'Position', [0.27, 0.01, 0.72, 0.98]);

    % 创建选项卡组
    handles.tabGroup = uitabgroup('Parent', panelDisplay, ...
                                 'Position', [0.01, 0.01, 0.98, 0.98]);

    % 数据预览选项卡
    handles.tabData = uitab(handles.tabGroup, 'Title', '数据预览');
    handles.axesData = axes('Parent', handles.tabData, ...
                           'Position', [0.1, 0.1, 0.85, 0.8]);
    title(handles.axesData, '加载数据后显示预览');

    % 分离结果选项卡
    handles.tabResults = uitab(handles.tabGroup, 'Title', '分离结果');
    handles.axesResults = axes('Parent', handles.tabResults, ...
                              'Position', [0.1, 0.1, 0.85, 0.8]);
    title(handles.axesResults, '执行分离后显示结果');

    % 方法对比选项卡
    handles.tabComparison = uitab(handles.tabGroup, 'Title', '方法对比');
    handles.axesComparison = axes('Parent', handles.tabComparison, ...
                                 'Position', [0.1, 0.1, 0.85, 0.8]);
    title(handles.axesComparison, '多方法对比分析');

    % 保存句柄
    guidata(fig, handles);

    %% 回调函数
    function loadWaveCallback(~, ~)
        h = guidata(gcf);
        [file, path] = uigetfile('*.mat', '选择波浪数据文件');
        if file == 0
            return;
        end

        set(h.statusText, 'String', '正在加载波浪数据...');
        drawnow;

        [success, msg] = controller.loadWave(fullfile(path, file));

        if success
            set(h.statusText, 'String', msg);
            % 显示数据预览
            plotDataPreview(h.axesData, controller.waveData);
        else
            errordlg(msg, '加载失败');
            set(h.statusText, 'String', '波浪数据加载失败');
        end
    end

    function loadWindCallback(~, ~)
        h = guidata(gcf);
        [file, path] = uigetfile({'*.xls;*.xlsx', 'Excel Files'}, ...
                                 '选择测风数据文件');
        if file == 0
            return;
        end

        set(h.statusText, 'String', '正在加载测风数据...');
        drawnow;

        [success, msg] = controller.loadWind(fullfile(path, file));
        set(h.statusText, 'String', msg);

        if ~success
            errordlg(msg, '加载失败');
        end
    end

    function syncDataCallback(~, ~)
        h = guidata(gcf);

        if isempty(controller.waveData) || isempty(controller.windData)
            errordlg('请先加载波浪数据和测风数据', '数据缺失');
            return;
        end

        set(h.statusText, 'String', '正在同步数据...');
        drawnow;

        [success, msg] = controller.synchronizeData(15);
        set(h.statusText, 'String', msg);

        if ~success
            errordlg(msg, '同步失败');
        end
    end

    function runSeparationCallback(~, ~)
        h = guidata(gcf);

        if isempty(controller.syncedData)
            errordlg('请先加载并同步数据', '数据缺失');
            return;
        end

        % 获取选中的方法
        selectedIdx = get(h.methodListbox, 'Value');
        if isempty(selectedIdx)
            errordlg('请至少选择一种分离方法', '方法未选择');
            return;
        end

        methodCodes = methodList(selectedIdx, 1);

        set(h.statusText, 'String', '正在执行分离分析...');
        drawnow;

        % 执行分离（处理所有数据）
        [success, msg] = controller.runSeparation(methodCodes);

        if success
            set(h.statusText, 'String', msg);
            msgbox('分离分析完成！', '成功');

            % 显示结果
            plotResults(h.axesResults, controller.results);
        else
            errordlg(msg, '分离失败');
            set(h.statusText, 'String', '分离分析失败');
        end
    end

    function plotComparisonCallback(~, ~)
        if isempty(controller.results)
            errordlg('请先执行分离分析', '无结果');
            return;
        end

        % 创建results文件夹
        if ~exist('results', 'dir')
            mkdir('results');
        end

        % 生成对比图表
        plotMethodsComparison(controller.results, 'results');
        msgbox('对比图表已生成并保存到 results/ 文件夹', '成功');
    end

    function exportResultsCallback(~, ~)
        h = guidata(gcf);

        if isempty(controller.results)
            errordlg('请先执行分离分析', '无结果');
            return;
        end

        [file, path] = uiputfile('*.xlsx', '保存结果文件');
        if file == 0
            return;
        end

        set(h.statusText, 'String', '正在导出结果...');
        drawnow;

        [~, name, ~] = fileparts(file);
        [success, msg] = controller.exportResults(fullfile(path, name), 'both');

        if success
            set(h.statusText, 'String', '结果导出成功');
            msgbox(msg, '导出成功');
        else
            errordlg(msg, '导出失败');
        end
    end

    function plotDataPreview(ax, waveData)
        % 绘制数据预览
        axes(ax);
        cla(ax);

        if isempty(waveData)
            return;
        end

        % 绘制有效波高时间序列
        plot(ax, waveData.time, waveData.h3, 'b-', 'LineWidth', 1.5);
        xlabel(ax, '时间');
        ylabel(ax, '有效波高 H_s (m)');
        title(ax, sprintf('波浪数据预览 - 共%d条记录', waveData.nRecords));
        grid(ax, 'on');
    end

    function plotResults(ax, results)
        % 绘制分离结果
        axes(ax);
        cla(ax);

        if isempty(results)
            return;
        end

        methods = fieldnames(results);
        colors = lines(length(methods));

        hold(ax, 'on');
        for i = 1:length(methods)
            methodName = methods{i};
            plot(ax, results.(methodName).time, results.(methodName).Hs_wind, ...
                 'Color', colors(i,:), 'LineWidth', 1.5, ...
                 'DisplayName', [methodName, ' (风浪)']);
        end
        hold(ax, 'off');

        xlabel(ax, '时间');
        ylabel(ax, '风浪有效波高 (m)');
        title(ax, '风浪分离结果');
        legend(ax, 'Location', 'best');
        grid(ax, 'on');
    end

end
