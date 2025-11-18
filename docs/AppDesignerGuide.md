# MATLAB App Designer 开发指南

本指南详细说明如何使用MATLAB App Designer创建专业的风涌浪分离应用界面。

## 📋 前提条件

- MATLAB R2019b或更高版本
- 已完成基础代码的配置（算法、控制器、工具函数）

## 🎨 界面设计

### 步骤1: 创建新的App

1. 在MATLAB命令窗口输入：
   ```matlab
   appdesigner
   ```

2. 选择"Blank App"创建空白应用

3. 将应用命名为：`WaveSeparationApp`

### 步骤2: 布局设计

#### 主窗口设置

- **Name**: 风涌浪分离系统 - Wave Separation System
- **Size**: 1400 x 800 pixels

#### 左侧控制面板 (Panel)

创建一个Panel，命名为`ControlPanel`：
- Position: [20, 20, 350, 760]
- Title: "控制面板"

在ControlPanel中添加以下组件：

##### 1. 数据加载区域

**Label** (数据加载标题):
- Text: "1. 数据加载"
- FontWeight: Bold
- FontSize: 14

**Button** (加载波浪数据):
- Text: "加载波浪数据 (MAT)"
- Tag: btnLoadWave
- ButtonPushedFcn: @btnLoadWavePushed

**Button** (加载测风数据):
- Text: "加载测风数据 (Excel)"
- Tag: btnLoadWind
- ButtonPushedFcn: @btnLoadWindPushed

**Button** (同步数据):
- Text: "同步数据"
- Tag: btnSyncData
- ButtonPushedFcn: @btnSyncDataPushed

**TextArea** (数据加载状态):
- Tag: txtDataStatus
- Editable: false
- Value: "未加载数据"

##### 2. 方法选择区域

**Label** (方法选择标题):
- Text: "2. 方法选择"
- FontWeight: Bold
- FontSize: 14

**ListBox** (方法列表):
- Tag: lstMethods
- Multiselect: On
- Items:
  ```
  PM法 (Earle, 1984)
  WH法 (Wang & Hwang, 2001)
  改进WH法 (Hwang et al., 2012)
  JP法 (Portilla et al., 2009)
  双峰谱法 (朱绍华等, 2017)
  林伊楠改进法 (2019)
  Hanson-Phillips法 (2001)
  WAVEWATCH III法
  ```

**Button** (执行分析):
- Text: "执行分离分析"
- Tag: btnRunAnalysis
- FontSize: 14
- FontWeight: Bold
- BackgroundColor: [0.2, 0.6, 0.2]
- FontColor: White
- ButtonPushedFcn: @btnRunAnalysisPushed

##### 3. 结果导出区域

**Label** (导出标题):
- Text: "3. 结果导出与可视化"
- FontWeight: Bold
- FontSize: 14

**Button** (生成图表):
- Text: "生成对比图表"
- Tag: btnPlotComparison
- ButtonPushedFcn: @btnPlotComparisonPushed

**Button** (导出Excel):
- Text: "导出Excel"
- Tag: btnExportExcel
- ButtonPushedFcn: @btnExportExcelPushed

**Button** (导出MAT):
- Text: "导出MAT文件"
- Tag: btnExportMAT
- ButtonPushedFcn: @btnExportMATPushed

#### 右侧显示区域

**TabGroup** (选项卡组):
- Tag: tabGroupMain
- Position: [390, 20, 990, 760]

创建以下选项卡：

##### Tab 1: 数据预览
- Title: "数据预览"
- Tag: tabDataPreview

添加UIAxes:
- Tag: axesDataPreview
- Position: 填充整个tab

##### Tab 2: 频谱分析
- Title: "频谱分析"
- Tag: tabSpectrum

添加UIAxes:
- Tag: axesSpectrum
- Position: 填充整个tab

##### Tab 3: 时间序列
- Title: "时间序列"
- Tag: tabTimeSeries

添加UIAxes:
- Tag: axesTimeSeries
- Position: 填充整个tab

##### Tab 4: 方法对比
- Title: "方法对比"
- Tag: tabComparison

添加UIAxes:
- Tag: axesComparison
- Position: 填充整个tab

##### Tab 5: 统计分析
- Title: "统计分析"
- Tag: tabStatistics

添加UITable:
- Tag: tblStatistics
- Position: 填充整个tab

## 💻 代码实现

### 步骤3: 添加属性

在代码视图的properties区域添加：

```matlab
properties (Access = private)
    controller  % WaveSeparationController实例
    methodCodes % 方法代码映射
end
```

### 步骤4: 初始化函数

在`startupFcn`中添加：

```matlab
function startupFcn(app)
    % 创建控制器
    app.controller = WaveSeparationController();

    % 方法代码映射
    app.methodCodes = containers.Map(...
        {'PM法 (Earle, 1984)', ...
         'WH法 (Wang & Hwang, 2001)', ...
         '改进WH法 (Hwang et al., 2012)', ...
         'JP法 (Portilla et al., 2009)', ...
         '双峰谱法 (朱绍华等, 2017)', ...
         '林伊楠改进法 (2019)', ...
         'Hanson-Phillips法 (2001)', ...
         'WAVEWATCH III法'}, ...
        {'PM', 'WH', 'WH_Improved', 'JP', 'BimodalSpectrum', ...
         'Lin', 'HansonPhillips', 'WWIII'});

    % 添加路径
    addpath(fullfile(pwd, 'algorithms'));
    addpath(fullfile(pwd, 'utils'));

    % 初始化显示
    title(app.axesDataPreview, '请加载数据');
end
```

### 步骤5: 回调函数实现

#### 加载波浪数据

```matlab
function btnLoadWavePushed(app, event)
    % 选择文件
    [file, path] = uigetfile('*.mat', '选择波浪数据文件');
    if file == 0
        return;
    end

    % 显示加载状态
    app.txtDataStatus.Value = '正在加载波浪数据...';
    drawnow;

    % 加载数据
    [success, msg] = app.controller.loadWave(fullfile(path, file));

    if success
        app.txtDataStatus.Value = msg;

        % 显示数据预览
        plotDataPreview(app);

        uialert(app.UIFigure, msg, '加载成功', 'Icon', 'success');
    else
        app.txtDataStatus.Value = '波浪数据加载失败';
        uialert(app.UIFigure, msg, '加载失败', 'Icon', 'error');
    end
end
```

#### 加载测风数据

```matlab
function btnLoadWindPushed(app, event)
    [file, path] = uigetfile({'*.xls;*.xlsx', 'Excel Files'}, ...
                             '选择测风数据文件');
    if file == 0
        return;
    end

    app.txtDataStatus.Value = '正在加载测风数据...';
    drawnow;

    [success, msg] = app.controller.loadWind(fullfile(path, file));

    if success
        app.txtDataStatus.Value = [app.txtDataStatus.Value, newline, msg];
        uialert(app.UIFigure, msg, '加载成功', 'Icon', 'success');
    else
        uialert(app.UIFigure, msg, '加载失败', 'Icon', 'error');
    end
end
```

#### 同步数据

```matlab
function btnSyncDataPushed(app, event)
    if isempty(app.controller.waveData) || isempty(app.controller.windData)
        uialert(app.UIFigure, '请先加载波浪数据和测风数据', ...
               '数据缺失', 'Icon', 'warning');
        return;
    end

    app.txtDataStatus.Value = '正在同步数据...';
    drawnow;

    [success, msg] = app.controller.synchronizeData(15);

    if success
        app.txtDataStatus.Value = msg;
        uialert(app.UIFigure, msg, '同步成功', 'Icon', 'success');
    else
        uialert(app.UIFigure, msg, '同步失败', 'Icon', 'error');
    end
end
```

#### 执行分离分析

```matlab
function btnRunAnalysisPushed(app, event)
    if isempty(app.controller.syncedData)
        uialert(app.UIFigure, '请先加载并同步数据', ...
               '数据缺失', 'Icon', 'warning');
        return;
    end

    % 获取选中的方法
    selectedNames = app.lstMethods.Value;
    if isempty(selectedNames)
        uialert(app.UIFigure, '请至少选择一种分离方法', ...
               '方法未选择', 'Icon', 'warning');
        return;
    end

    % 转换为方法代码
    selectedCodes = cell(length(selectedNames), 1);
    for i = 1:length(selectedNames)
        selectedCodes{i} = app.methodCodes(selectedNames{i});
    end

    % 显示进度对话框
    d = uiprogressdlg(app.UIFigure, 'Title', '正在分析', ...
                     'Message', '执行风涌浪分离分析...', ...
                     'Indeterminate', 'on');
    drawnow;

    % 执行分离
    [success, msg] = app.controller.runSeparation(selectedCodes);

    close(d);

    if success
        uialert(app.UIFigure, msg, '分析完成', 'Icon', 'success');

        % 显示结果
        plotTimeSeries(app);
        plotStatistics(app);
    else
        uialert(app.UIFigure, msg, '分析失败', 'Icon', 'error');
    end
end
```

#### 生成对比图表

```matlab
function btnPlotComparisonPushed(app, event)
    if isempty(app.controller.results)
        uialert(app.UIFigure, '请先执行分离分析', ...
               '无结果', 'Icon', 'warning');
        return;
    end

    % 创建results文件夹
    if ~exist('results', 'dir')
        mkdir('results');
    end

    % 显示进度
    d = uiprogressdlg(app.UIFigure, 'Title', '生成图表', ...
                     'Message', '正在生成对比图表...', ...
                     'Indeterminate', 'on');
    drawnow;

    % 生成图表
    plotMethodsComparison(app.controller.results, 'results');

    close(d);

    uialert(app.UIFigure, ...
           '对比图表已生成并保存到 results/ 文件夹', ...
           '成功', 'Icon', 'success');
end
```

#### 导出结果

```matlab
function btnExportExcelPushed(app, event)
    if isempty(app.controller.results)
        uialert(app.UIFigure, '请先执行分离分析', ...
               '无结果', 'Icon', 'warning');
        return;
    end

    [file, path] = uiputfile('*.xlsx', '保存Excel文件');
    if file == 0
        return;
    end

    [~, name, ~] = fileparts(file);
    [success, msg] = app.controller.exportResults(...
        fullfile(path, name), 'excel');

    if success
        uialert(app.UIFigure, msg, '导出成功', 'Icon', 'success');
    else
        uialert(app.UIFigure, msg, '导出失败', 'Icon', 'error');
    end
end

function btnExportMATPushed(app, event)
    if isempty(app.controller.results)
        uialert(app.UIFigure, '请先执行分离分析', ...
               '无结果', 'Icon', 'warning');
        return;
    end

    [file, path] = uiputfile('*.mat', '保存MAT文件');
    if file == 0
        return;
    end

    [~, name, ~] = fileparts(file);
    [success, msg] = app.controller.exportResults(...
        fullfile(path, name), 'mat');

    if success
        uialert(app.UIFigure, msg, '导出成功', 'Icon', 'success');
    else
        uialert(app.UIFigure, msg, '导出失败', 'Icon', 'error');
    end
end
```

### 步骤6: 辅助绘图函数

```matlab
% 数据预览
function plotDataPreview(app)
    if isempty(app.controller.waveData)
        return;
    end

    cla(app.axesDataPreview);

    plot(app.axesDataPreview, ...
         app.controller.waveData.time, ...
         app.controller.waveData.h3, 'b-', 'LineWidth', 1.5);

    xlabel(app.axesDataPreview, '时间');
    ylabel(app.axesDataPreview, '有效波高 H_s (m)');
    title(app.axesDataPreview, ...
          sprintf('波浪数据预览 - 共%d条记录', ...
                 app.controller.waveData.nRecords));
    grid(app.axesDataPreview, 'on');
end

% 时间序列
function plotTimeSeries(app)
    if isempty(app.controller.results)
        return;
    end

    cla(app.axesTimeSeries);

    methods = fieldnames(app.controller.results);
    colors = lines(length(methods));

    hold(app.axesTimeSeries, 'on');
    for i = 1:length(methods)
        methodName = methods{i};
        plot(app.axesTimeSeries, ...
             app.controller.results.(methodName).time, ...
             app.controller.results.(methodName).Hs_wind, ...
             'Color', colors(i,:), 'LineWidth', 1.5, ...
             'DisplayName', methodName);
    end
    hold(app.axesTimeSeries, 'off');

    xlabel(app.axesTimeSeries, '时间');
    ylabel(app.axesTimeSeries, '风浪有效波高 (m)');
    title(app.axesTimeSeries, '风浪时间序列对比');
    legend(app.axesTimeSeries, 'Location', 'best');
    grid(app.axesTimeSeries, 'on');
end

% 统计表格
function plotStatistics(app)
    if isempty(app.controller.results)
        return;
    end

    compTable = compareMethodsStatistics(app.controller.results);
    app.tblStatistics.Data = compTable;
end
```

## 🎯 完整功能清单

- [x] 数据加载（波浪、测风）
- [x] 数据同步
- [x] 8种方法选择
- [x] 分离分析执行
- [x] 数据预览
- [x] 频谱显示
- [x] 时间序列可视化
- [x] 方法对比
- [x] 统计分析表格
- [x] 结果导出（Excel、MAT）
- [x] 图表生成

## 💡 增强功能建议

1. **进度条显示**：在长时间计算时显示进度
2. **参数调整**：允许用户调整同步时间窗口等参数
3. **单记录分析**：添加查看单条记录详细分析的功能
4. **谱图显示**：显示二维方向谱的极坐标图
5. **批量处理**：支持批量处理多个文件

## 📦 打包发布

### 创建独立应用

1. 在App Designer中，选择 **Share > Standalone Desktop App**
2. 填写应用信息
3. 添加必要的文件（algorithms/, utils/文件夹）
4. 编译并测试

### 创建安装程序

使用MATLAB Compiler生成安装程序，用户无需MATLAB即可运行。

## 🔍 调试技巧

1. 使用断点调试回调函数
2. 在命令窗口测试控制器方法
3. 检查数据格式和维度
4. 查看错误堆栈跟踪

## 📝 最佳实践

1. **错误处理**：所有用户操作都应有错误提示
2. **进度反馈**：长时间操作显示进度
3. **数据验证**：加载后验证数据格式
4. **用户友好**：提供清晰的说明和提示

---

完成以上步骤后，您将拥有一个功能完整、界面美观的风涌浪分离App Designer应用！
