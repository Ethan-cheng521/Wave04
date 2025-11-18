# 风涌浪分离系统用户手册

## 📖 目录

1. [系统简介](#系统简介)
2. [安装与配置](#安装与配置)
3. [数据准备](#数据准备)
4. [使用教程](#使用教程)
5. [方法说明](#方法说明)
6. [结果解读](#结果解读)
7. [常见问题](#常见问题)
8. [技术支持](#技术支持)

## 系统简介

### 什么是风涌浪分离？

海洋波浪通常由两部分组成：
- **风浪（Wind Sea）**：受当地风场直接驱动产生的波浪
- **涌浪（Swell）**：来自远处或早期风场产生、已脱离风场的波浪

风涌浪分离是将海浪谱分解为风浪成分和涌浪成分的过程，对海洋工程、船舶设计、海洋预报等领域具有重要意义。

### 系统功能

本系统实现了8种经典的风涌浪分离方法：
- 6种基于一维能量谱的方法
- 2种基于二维方向谱的方法

支持功能：
- 自动数据加载与同步
- 多方法对比分析
- 可视化结果展示
- 结果导出

## 安装与配置

### 系统要求

- **软件**：MATLAB R2019b或更高版本
- **推荐**：MATLAB R2021a或更高（更好的图形支持）
- **硬件**：4GB RAM以上，建议8GB
- **磁盘空间**：至少1GB可用空间

### 安装步骤

1. 下载系统文件包
2. 解压到任意目录（建议路径不含中文）
3. 打开MATLAB
4. 将系统目录添加到MATLAB路径：
   ```matlab
   addpath(genpath('/path/to/Wave04'))
   ```

### 验证安装

运行以下命令验证：
```matlab
controller = WaveSeparationController();
methods = controller.getAvailableMethods();
disp(methods);
```

如果显示8种方法列表，说明安装成功。

## 数据准备

### 波浪数据格式

**文件名**：`waveTble.mat`
**格式**：MATLAB MAT文件，包含table变量

**数据结构**：

| 列号 | 字段名 | 说明 | 单位 |
|------|--------|------|------|
| 1 | datetime | 观测时间 | - |
| 2 | hmax | 最大波高 | m |
| 3 | tmax | 谱峰周期Tp | s |
| 4 | h10 | 1/10波高 | m |
| 5 | t10 | 1/10波周期 | s |
| 6 | h3 | 有效波高Hs (1/3波高) | m |
| 7 | t3 | 有效波周期 | s |
| 8 | ha | 平均波高 | m |
| 9 | ta | 平均波周期 | s |
| 10 | Corpoint | 波数 | - |
| 11 | Dmain | 主波向 | 度 |
| 12 | dirSpectrum | 方向谱数据 | - |
| 13 | energySpectrum | 能量谱数据 | - |

**频谱数据**：
- **方向谱**：100×72或99×72矩阵（频率×方向）
  - 频率范围：0.041 - 0.627 Hz
  - 方向范围：0 - 355°，间隔5°
- **能量谱**：300×1向量
  - 频率范围：0.041 - 0.627 Hz
  - 频率分辨率：0.002 Hz

### 测风数据格式

**文件名**：任意Excel文件（.xls或.xlsx）
**推荐命名**：包含测站和时间信息

**数据结构**：

| 列号 | 字段名 | 说明 | 单位 |
|------|--------|------|------|
| 1 | datetime | 观测时间 | - |
| 2 | windSpeed | 风速 | m/s |
| 3 | windDir | 风向 | 度 |
| 4 | maxSpeed | 最大风速（可选） | m/s |
| 5 | maxDir | 最大风向（可选） | 度 |
| ... | ... | 其他字段（可选） | - |

**注意事项**：
1. 时间格式必须为MATLAB datetime或可转换的格式
2. 风速不能为负值
3. 风向范围：0-360度（气象约定：来向）

### 数据示例

创建示例数据（用于测试）：

```matlab
% 创建波浪数据示例
time = datetime(2024,1,1):hours(1):datetime(2024,1,7);
nRecords = length(time);

waveTable = table(time', ...
                  rand(nRecords,1)*3 + 1,  ... % hmax
                  rand(nRecords,1)*5 + 6,  ... % tmax
                  'VariableNames', {'datetime', 'hmax', 'tmax'});

% 保存
save('test_data/waveTble.mat', 'waveTable');
```

## 使用教程

### 方式一：命令行模式（快速开始）

#### 1. 创建控制器

```matlab
% 创建控制器实例
controller = WaveSeparationController();
```

#### 2. 加载数据

```matlab
% 加载波浪数据
[success, msg] = controller.loadWave('test_data/waveTble.mat');
if success
    disp(msg);
end

% 加载测风数据
[success, msg] = controller.loadWind('test_data/wind_data.xls');
if success
    disp(msg);
end
```

#### 3. 同步数据

```matlab
% 同步数据（默认15分钟时间窗口）
[success, msg] = controller.synchronizeData(15);
if success
    disp(msg);
end
```

#### 4. 执行分离

```matlab
% 选择方法
methods = {'PM', 'WH', 'WH_Improved', 'JP'};

% 执行分离
[success, msg] = controller.runSeparation(methods);
if success
    disp('分离完成！');
end
```

#### 5. 查看结果

```matlab
% 获取统计信息
stats = controller.getResultStatistics();

% 显示PM法的结果
fprintf('PM法 - 风浪平均波高: %.2f m\n', stats.PM.Hs_wind_mean);
fprintf('PM法 - 涌浪平均波高: %.2f m\n', stats.PM.Hs_swell_mean);
```

#### 6. 导出结果

```matlab
% 导出Excel和MAT文件
controller.exportResults('results/my_analysis', 'both');

% 生成对比图表
plotMethodsComparison(controller.results, 'results');
```

### 方式二：使用GUI界面

#### 1. 启动GUI

```matlab
% 方式A：使用简易GUI
WaveSeparationGUI

% 方式B：使用App Designer版本（如已创建）
WaveSeparationApp
```

#### 2. 加载数据

1. 点击"加载波浪数据"按钮
2. 选择`waveTble.mat`文件
3. 点击"加载测风数据"按钮
4. 选择Excel文件

#### 3. 同步数据

点击"同步数据"按钮，系统将自动匹配时间最接近的数据。

#### 4. 选择方法

在方法列表中选择要使用的分离方法（可多选）：
- 按住Ctrl（Windows）或Cmd（Mac）进行多选
- 建议先选择2-3种方法测试

#### 5. 执行分析

点击"执行分离分析"按钮，等待计算完成。

#### 6. 查看结果

- **数据预览**标签：查看原始数据
- **分离结果**标签：查看分离后的时间序列
- **方法对比**标签：对比不同方法的结果

#### 7. 导出结果

- 点击"导出结果"按钮
- 选择保存位置和文件名
- 系统将生成Excel和MAT文件

### 方式三：使用示例脚本

运行预设的示例脚本：

```matlab
example_usage
```

该脚本包含完整的分析流程，适合学习和测试。

## 方法说明

### 一维谱方法对比

| 方法 | 优点 | 缺点 | 适用场景 |
|------|------|------|----------|
| **PM法** | 计算快速，原理简单 | 精度一般，依赖风速 | 快速评估 |
| **WH法** | 考虑波陡特性 | 需要风速数据 | 常规分析 |
| **改进WH法** | 精度较高 | 计算复杂 | 精细分析 |
| **JP法** | 可识别多个波系统 | 计算耗时 | 复杂海况 |
| **双峰谱法** | 适用于明显双峰谱 | 需要显著双峰 | 双峰海况 |
| **林伊楠法** | 综合多种方法优点 | 参数较多 | 近岸海域 |

### 二维谱方法对比

| 方法 | 优点 | 缺点 | 适用场景 |
|------|------|------|----------|
| **Hanson-Phillips** | 考虑方向信息 | 需要完整方向谱 | 有方向谱数据 |
| **WAVEWATCH III** | 理论完善 | 计算复杂 | 数值模式验证 |

### 方法选择建议

**情况1：只有能量谱数据**
- 使用一维谱方法（PM、WH、改进WH、JP、双峰谱、林伊楠）

**情况2：有完整方向谱数据**
- 可选择二维谱方法（Hanson-Phillips、WAVEWATCH III）
- 也可使用一维方法（将方向谱积分为能量谱）

**情况3：无风速数据**
- 使用双峰谱法（不需要风速）
- 其他方法也可运行，但精度降低

**情况4：需要快速评估**
- 使用PM法或WH法

**情况5：需要高精度分析**
- 使用改进WH法或JP法
- 建议同时运行多种方法对比

## 结果解读

### 输出参数说明

每种方法输出以下参数：

1. **Hs_wind**：风浪有效波高 (m)
   - 反映当地风场驱动的波浪强度
   - 与当前风速相关性强

2. **Tp_wind**：风浪谱峰周期 (s)
   - 通常较短（4-10秒）
   - 随风速增大而增大

3. **Hs_swell**：涌浪有效波高 (m)
   - 反映远洋传来的波浪强度
   - 与当前风速相关性弱

4. **Tp_swell**：涌浪谱峰周期 (s)
   - 通常较长（10-20秒）
   - 反映涌浪来源距离

5. **f_sep**：分割频率 (Hz)
   - 风浪和涌浪的分界频率
   - 仅一维方法输出

6. **Dm_wind/Dm_swell**：主波向 (度)
   - 风浪/涌浪的传播方向
   - 仅二维方法输出

### 结果质量评估

#### 1. 合理性检查

- 风浪波高应小于总波高
- 涌浪周期应大于风浪周期
- 风浪方向应接近风向（二维方法）

#### 2. 方法一致性

- 多种方法结果应大致相近
- 如差异很大，检查数据质量

#### 3. 物理意义

- 风浪与风速应有相关性
- 涌浪可能与当前风场无关

### 典型场景

#### 场景1：纯风浪（年轻海况）

- Hs_wind >> Hs_swell
- Tp_wind = 5-8秒
- 风浪方向≈风向

#### 场景2：纯涌浪（无风或微风）

- Hs_swell >> Hs_wind
- Tp_swell = 12-18秒
- 涌浪方向可能与风向不同

#### 场景3：混合海况（最常见）

- Hs_wind ≈ Hs_swell
- 存在明显的双峰谱结构
- 风浪和涌浪方向可能不同

## 常见问题

### Q1：数据加载失败

**问题**：点击加载按钮后显示错误

**可能原因**：
1. 文件格式不正确
2. 文件路径包含中文
3. 数据结构不符合要求

**解决方案**：
1. 检查文件是否为MAT或Excel格式
2. 将文件移到英文路径
3. 使用`load`命令手动检查文件内容

### Q2：同步匹配率很低

**问题**：同步后匹配率低于50%

**可能原因**：
1. 波浪和测风数据时间范围不重叠
2. 时间格式不一致
3. 时间窗口太小

**解决方案**：
```matlab
% 增大时间窗口
controller.synchronizeData(30);  % 改为30分钟

% 检查时间范围
disp(controller.waveData.time([1,end]));
disp(controller.windData.time([1,end]));
```

### Q3：某些方法结果异常

**问题**：个别方法的结果明显不合理

**可能原因**：
1. 数据质量问题（含NaN或异常值）
2. 方法不适用于当前海况
3. 风速数据缺失

**解决方案**：
1. 检查数据：
   ```matlab
   % 检查波高数据
   sum(isnan(controller.syncedData.h3))
   sum(controller.syncedData.h3 < 0)
   ```

2. 尝试其他方法

3. 对于无风速的情况，使用双峰谱法

### Q4：程序运行很慢

**问题**：处理大量数据时等待时间长

**解决方案**：
1. 先用小数据集测试：
   ```matlab
   % 只处理前100条记录
   controller.runSeparation(methods, 1:100);
   ```

2. 减少使用的方法数量

3. 关闭不必要的图形窗口

### Q5：导出文件找不到

**问题**：导出成功但找不到文件

**解决方案**：
```matlab
% 查看当前工作目录
pwd

% 指定完整路径
controller.exportResults('C:/Users/YourName/Desktop/results', 'both');
```

### Q6：方向谱方法无法运行

**问题**：Hanson-Phillips或WWIII方法报错

**可能原因**：
- 方向谱数据缺失或格式错误

**解决方案**：
```matlab
% 检查方向谱数据
idx = 1;  % 检查第一条记录
if iscell(controller.syncedData.dirSpectrum)
    dirSpec = controller.syncedData.dirSpectrum{idx};
else
    dirSpec = controller.syncedData.dirSpectrum(idx,:,:);
end

% 显示维度
size(dirSpec)  % 应该是 [100或99, 72]
```

## 技术支持

### 获取帮助

1. **查看函数帮助**：
   ```matlab
   help WaveSeparationController
   help PM_method
   ```

2. **查看文档**：
   - README.md：系统概述
   - UserManual.md：用户手册（本文件）
   - AppDesignerGuide.md：App Designer开发指南

3. **示例代码**：
   - example_usage.m：完整示例
   - 各算法文件的注释

### 错误报告

如遇到问题，请提供：
1. MATLAB版本
2. 错误信息（完整的错误堆栈）
3. 数据格式说明
4. 重现步骤

### 版本更新

查看最新版本和更新日志：
- 检查GitHub仓库
- 阅读CHANGELOG.md

---

## 附录

### A. 术语表

| 术语 | 英文 | 说明 |
|------|------|------|
| 风浪 | Wind Sea | 当地风场驱动的波浪 |
| 涌浪 | Swell | 已脱离风场的波浪 |
| 有效波高 | Significant Wave Height (Hs, H1/3) | 最大1/3波浪的平均波高 |
| 谱峰周期 | Peak Period (Tp) | 能量谱峰值对应的周期 |
| 能量谱 | Energy Spectrum | 波浪能量随频率的分布 |
| 方向谱 | Directional Spectrum | 波浪能量随频率和方向的分布 |
| 谱矩 | Spectral Moment | 谱的矩，用于计算波浪参数 |
| 波龄 | Wave Age | 相速度与风速的比值 |

### B. 单位换算

| 参数 | 单位 | 换算 |
|------|------|------|
| 波高 | m | - |
| 周期 | s | - |
| 频率 | Hz | f = 1/T |
| 波长 | m | L = gT²/(2π) (深水) |
| 风速 | m/s | 1 m/s = 1.94 knots |
| 方向 | 度 | 0°=北, 90°=东 (数学约定) |

### C. 参考波高等级

| 等级 | Hs (m) | 描述 |
|------|--------|------|
| 0 | < 0.1 | 无浪 |
| 1 | 0.1 - 0.5 | 微浪 |
| 2 | 0.5 - 1.25 | 小浪 |
| 3 | 1.25 - 2.5 | 中浪 |
| 4 | 2.5 - 4.0 | 大浪 |
| 5 | 4.0 - 6.0 | 巨浪 |
| 6 | 6.0 - 9.0 | 狂浪 |
| 7 | > 9.0 | 狂涛 |

---

**祝您使用愉快！如有问题欢迎反馈。**
