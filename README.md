# 风涌浪分离系统 Wave Separation System

一个完整的MATLAB风涌浪分离分析系统，实现了8种经典的风涌浪分离方法，支持一维能量谱和二维方向谱分析。

## 🌊 功能特点

- **8种分离方法**：包括6种一维谱法和2种二维谱法
- **自动数据同步**：智能匹配波浪数据和测风数据
- **可视化对比**：多方法结果对比、时间序列分析、统计分布
- **结果导出**：支持Excel和MAT格式导出
- **图形界面**：提供简易GUI和App Designer模板

## 📊 实现的方法

### 一维谱法（基于能量谱）

1. **PM法** (Earle, 1984)
   - 基于PM风浪谱的快速分割方法
   - 文献：Earle M D. Development of algorithms for separation of sea and swell[R]. 1984.

2. **WH法** (Wang & Hwang, 2001)
   - 利用波陡特性的分离方法
   - 文献：Wang D W, Hwang P A. An operational method for separating wind sea and swell[J]. 2001.

3. **改进WH法** (Hwang et al., 2012)
   - 谱积分方法
   - 文献：Hwang P A, et al. Wind sea and swell separation by spectrum integration[J]. 2012.

4. **JP法** (Portilla et al., 2009)
   - 谱分解和波系统识别
   - 文献：Portilla J, et al. Spectral partitioning and identification[J]. 2009.

5. **双峰谱法** (朱绍华等, 2017)
   - 使用JONSWAP谱拟合双峰结构
   - 文献：朱绍华, 等. 基于双峰海浪谱的风浪和涌浪分离应用研究[J]. 2017.

6. **林伊楠改进法** (林伊楠等, 2019)
   - 结合Earle和Hwang方法，适用于台湾海峡
   - 文献：林伊楠, 等. 台湾海峡风涌浪分离方法研究[J]. 2019.

### 二维谱法（基于方向谱）

7. **Hanson-Phillips法** (Hanson & Phillips, 2001)
   - 基于Komen判别式的二维谱分离
   - 文献：Hanson J L, Phillips O M. Automated analysis of ocean surface directional wave spectra[J]. 2001.

8. **WAVEWATCH III法**
   - 基于谱矩计算的方法
   - 文献：Tolman H L, et al. WAVEWATCH III User Manual v6.07[M]. 2019.

## 📁 项目结构

```
Wave04/
├── algorithms/              # 核心算法
│   ├── PM_method.m
│   ├── WH_method.m
│   ├── WH_improved_method.m
│   ├── JP_method.m
│   ├── BimodalSpectrum_method.m
│   ├── Lin_method.m
│   ├── HansonPhillips_method.m
│   └── WWIII_method.m
├── utils/                   # 工具函数
│   ├── loadWaveData.m
│   ├── loadWindData.m
│   ├── syncWaveWindData.m
│   ├── extractSpectrumVectors.m
│   ├── exportResults.m
│   ├── plotSpectrumComparison.m
│   ├── compareMethodsStatistics.m
│   └── plotMethodsComparison.m
├── WaveSeparationController.m  # 主控制器类
├── WaveSeparationGUI.m         # 简易GUI程序
├── example_usage.m             # 示例使用脚本
├── test_data/                  # 测试数据目录（需自行放置）
├── results/                    # 结果输出目录
├── docs/                       # 文档
│   └── AppDesignerGuide.md    # App Designer开发指南
└── README.md                   # 本文件
```

## 🚀 快速开始

### 1. 环境要求

- MATLAB R2019b或更高版本
- 推荐使用R2021a或更高版本（更好的图形支持）

### 2. 数据准备

将数据文件放入`test_data/`文件夹：

**波浪数据** (`waveTble.mat`)：
- 格式：MATLAB table
- 第1列：datetime（时间）
- 第2-11列：波浪参数（hmax, tmax, h10, t10, h3, t3, ha, ta, Corpoint, Dmain）
- 第12列：dirSpectrum（方向谱，100×72或99×72矩阵）
- 第13列：energySpectrum（能量谱，300×1向量）

**测风数据** (`广西W2同步测风（2024.1-2024.11）.xls`)：
- 格式：Excel文件
- 第1列：日期时间
- 第2列：风速 (m/s)
- 第3列：风向 (度)
- 其他列：最大风速、风向等（可选）

### 3. 运行方式

#### 方式一：使用示例脚本（推荐新手）

```matlab
% 在MATLAB命令窗口中运行
example_usage
```

该脚本会：
1. 加载数据
2. 同步波浪和测风数据
3. 执行所有一维方法的分离
4. 生成对比图表
5. 导出结果

#### 方式二：使用GUI界面

```matlab
% 启动GUI
WaveSeparationGUI
```

通过图形界面进行操作：
1. 点击"加载波浪数据"和"加载测风数据"
2. 点击"同步数据"
3. 在列表中选择要使用的方法
4. 点击"执行分离分析"
5. 查看结果并导出

#### 方式三：使用控制器类（高级用户）

```matlab
% 创建控制器
controller = WaveSeparationController();

% 加载数据
controller.loadWave('test_data/waveTble.mat');
controller.loadWind('test_data/广西W2同步测风（2024.1-2024.11）.xls');

% 同步数据
controller.synchronizeData(15);

% 执行分离（选择方法）
methods = {'PM', 'WH', 'WH_Improved', 'JP', 'BimodalSpectrum', 'Lin'};
controller.runSeparation(methods);

% 导出结果
controller.exportResults('results/my_results', 'both');

% 生成对比图表
plotMethodsComparison(controller.results, 'results');
```

## 📈 结果解读

### 输出参数

每种方法输出以下参数：

- **Hs_wind**: 风浪有效波高 (m)
- **Tp_wind**: 风浪谱峰周期 (s)
- **Hs_swell**: 涌浪有效波高 (m)
- **Tp_swell**: 涌浪谱峰周期 (s)
- **f_sep**: 分割频率 (Hz) - 仅一维方法
- **Dm_wind/Dm_swell**: 主波向 (度) - 仅二维方法

### 可视化图表

系统自动生成以下图表：

1. **时间序列对比图**：各方法的风浪和涌浪参数随时间变化
2. **箱线图**：参数的统计分布对比
3. **散点图**：风浪与涌浪的关系
4. **相关性热图**：各方法之间的相关性

## 🔧 高级功能

### 自定义分析

```matlab
% 只处理特定时间段的数据
recordIndices = 1:100;  % 处理前100条记录
controller.runSeparation(methods, recordIndices);

% 获取统计信息
stats = controller.getResultStatistics();

% 查看统计结果
disp(stats.PM);
```

### 修改同步时间窗口

```matlab
% 默认15分钟，可修改为其他值
controller.synchronizeData(30);  % 30分钟时间窗口
```

### 单独使用算法函数

```matlab
% 直接调用算法函数
[f_sep, Hs_wind, Tp_wind, Hs_swell, Tp_swell] = PM_method(freq, S_f, U10);
```

## 📚 创建App Designer应用

如需创建完整的App Designer应用，请参考 `docs/AppDesignerGuide.md`。

该文档包含：
- App Designer界面设计步骤
- 组件布局建议
- 回调函数实现
- 完整的代码模板

## ⚠️ 注意事项

1. **数据格式**：确保波浪数据和测风数据的格式符合要求
2. **时间同步**：波浪和测风数据的时间应大致对应，默认允许15分钟误差
3. **方向谱方法**：二维方法（Hanson-Phillips和WWIII）需要完整的方向谱数据
4. **计算时间**：处理大量数据时可能需要较长时间，建议先用小数据集测试
5. **内存占用**：二维谱数据较大，注意内存使用

## 🐛 常见问题

### Q1: 加载数据时报错
A: 检查文件路径和数据格式，确保MAT文件包含table格式的数据。

### Q2: 同步匹配率很低
A: 检查波浪和测风数据的时间范围是否重叠，可尝试增大时间窗口。

### Q3: 某些方法结果异常
A: 可能是数据质量问题，检查是否有大量NaN或异常值。

### Q4: 二维方法无法运行
A: 确保方向谱数据存在且格式正确（100×72或99×72矩阵）。

## 📖 参考文献

1. Earle M D. Development of algorithms for separation of sea and swell[R]. National Data Buoy Center Tech, 1984: 53.

2. Wang D W, Hwang P A. An operational method for separating wind sea and swell from ocean wave spectra[J]. Journal of Atmospheric and Oceanic Technology, 2001, 18(12): 2052-2062.

3. Hwang P A, Ocampo-Torres F J, García-Nava H. Wind sea and swell separation of 1D wave spectrum by a spectrum integration method[J]. Journal of Atmospheric and Oceanic Technology, 2012, 29(1): 116-128.

4. Portilla J, Ocampo-Torres F J, Monbaliu J. Spectral partitioning and identification of wind sea and swell[J]. Journal of Atmospheric and Oceanic Technology, 2009, 26(1): 107-122.

5. 朱绍华, 于文太, 李广帅, 等. 基于双峰海浪谱的风浪和涌浪分离应用研究[J]. 中国造船, 2017, 58(4): 160-167.

6. 林伊楠, 陶爱峰, 李雪丁, 等. 台湾海峡风涌浪分离方法研究[J]. 海洋学报, 2019, 41(11): 25-34.

7. Hanson J L, Phillips O M. Automated analysis of ocean surface directional wave spectra[J]. Journal of Atmospheric and Oceanic Technology, 2001, 18(2): 277-293.

8. Tolman H L, Abdolali A, Accensi M, et al. User manual and system documentation of WAVEWATCH III® version 6.07[M]. USA: NOAA, 2019.

## 📝 版权与许可

本项目用于学术研究和教育目的。使用本系统进行研究时，请引用相关的原始文献。

## 🤝 贡献

欢迎提出问题和改进建议！

## 📧 联系方式

如有问题，请通过GitHub Issues联系。

---

**祝使用愉快！Good luck with your wave analysis! 🌊**
