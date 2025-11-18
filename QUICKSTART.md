# 快速开始指南 - Quick Start Guide

## 🚀 5分钟上手

### 步骤1: 准备数据

将您的数据文件放入`test_data/`文件夹：
```
test_data/
├── waveTble.mat                          # 波浪数据
└── 广西W2同步测风（2024.1-2024.11）.xls    # 测风数据
```

### 步骤2: 运行示例

在MATLAB命令窗口输入：

```matlab
% 运行示例脚本
example_usage
```

等待几分钟，程序将：
1. ✅ 加载数据
2. ✅ 同步波浪和测风数据
3. ✅ 执行6种分离方法
4. ✅ 生成对比图表
5. ✅ 导出结果到`results/`文件夹

### 步骤3: 查看结果

结果保存在`results/`文件夹：
- `separation_results.xlsx` - Excel格式的分离结果
- `separation_results.mat` - MATLAB格式的完整数据
- `time_series_comparison.png` - 时间序列对比图
- `scatter_comparison.png` - 散点图对比
- 其他图表...

---

## 💡 使用GUI界面

如果您更喜欢图形界面：

```matlab
% 启动GUI
WaveSeparationGUI
```

按照界面提示操作：
1. 点击"加载波浪数据"
2. 点击"加载测风数据"
3. 点击"同步数据"
4. 选择分离方法（可多选）
5. 点击"执行分离分析"
6. 查看结果并导出

---

## 🎯 自定义分析

### 只运行特定方法

```matlab
controller = WaveSeparationController();
controller.loadWave('test_data/waveTble.mat');
controller.loadWind('test_data/广西W2同步测风（2024.1-2024.11）.xls');
controller.synchronizeData(15);

% 只运行PM法和WH法
controller.runSeparation({'PM', 'WH'});
```

### 只处理部分数据

```matlab
% 只处理前100条记录
controller.runSeparation({'PM', 'WH'}, 1:100);
```

### 调整同步时间窗口

```matlab
% 使用30分钟时间窗口
controller.synchronizeData(30);
```

---

## 📊 8种分离方法

| 编号 | 方法名 | 类型 | 需要风速 | 需要方向谱 |
|------|--------|------|----------|-----------|
| 1 | PM | 一维 | 是 | 否 |
| 2 | WH | 一维 | 是 | 否 |
| 3 | WH_Improved | 一维 | 是 | 否 |
| 4 | JP | 一维 | 是 | 否 |
| 5 | BimodalSpectrum | 一维 | 否 | 否 |
| 6 | Lin | 一维 | 是 | 否 |
| 7 | HansonPhillips | 二维 | 是 | 是 |
| 8 | WWIII | 二维 | 是 | 是 |

**推荐组合**：
- **标准分析**：PM + WH + WH_Improved
- **精细分析**：WH_Improved + JP + Lin
- **无风速数据**：BimodalSpectrum
- **有方向谱数据**：HansonPhillips + WWIII

---

## ⚠️ 常见问题速查

### 问题：找不到数据文件
**解决**：使用绝对路径
```matlab
controller.loadWave('C:/Users/YourName/Data/waveTble.mat');
```

### 问题：同步匹配率低
**解决**：增大时间窗口
```matlab
controller.synchronizeData(30);  % 从15分钟改为30分钟
```

### 问题：程序运行慢
**解决**：先用小数据集测试
```matlab
controller.runSeparation(methods, 1:100);  % 只处理前100条
```

### 问题：方向谱方法报错
**解决**：先检查方向谱数据是否存在
```matlab
% 检查第1条记录的方向谱
if iscell(controller.syncedData.dirSpectrum)
    dirSpec = controller.syncedData.dirSpectrum{1};
    disp(size(dirSpec));  % 应显示 [100, 72] 或 [99, 72]
end
```

---

## 📖 更多信息

- **完整文档**：查看`README.md`
- **用户手册**：查看`docs/UserManual.md`
- **App Designer**：查看`docs/AppDesignerGuide.md`
- **算法原理**：查看各算法文件的注释

---

## 🎓 学习路径

1. **新手**：运行`example_usage.m`，理解基本流程
2. **进阶**：使用GUI界面，尝试不同方法组合
3. **高级**：直接使用控制器类，自定义分析
4. **专家**：修改算法参数，开发新方法

---

## 🆘 获取帮助

```matlab
% 查看函数帮助
help WaveSeparationController
help PM_method

% 查看可用方法
controller = WaveSeparationController();
methods = controller.getAvailableMethods();
disp(methods);
```

---

**准备好了吗？开始您的波浪分析之旅吧！🌊**
