# Skills 安装说明

本项目已安装以下 Godot 游戏开发技能：

## 已安装的 Skills

### 1. godot-master ⭐⭐⭐⭐⭐
**主控技能 - 适用于所有 Godot 开发任务**

- 📦 包含 94 个专业微技能
- 🎯 架构决策框架
- ⚡ 性能优化指南
- 🔧 最佳实践集合

**何时使用**:
- 启动新的 Godot 项目
- 设计游戏架构
- 构建实体/组件系统
- 调试性能或物理问题
- 选择 2D/3D 方案
- 实现多人游戏
- 优化绘制调用或脚本时间

**位置**: `.trae/skills/godot-master/`

---

### 2. godot-economy-system ⭐⭐⭐⭐
**经济系统专家 - 适用于商业/经济游戏**

**包含功能**:
- 💰 货币管理（多币种、钱包系统）
- 🛒 商店系统（买/卖价格、库存限制）
- 📈 动态定价（供需关系）
- 🎲 战利品表（加权掉落、稀有度）
- ⚖️ 经济平衡（通胀控制、货币 sinks）

**何时使用**:
- 实现货币系统
- 创建商店和交易
- 设计掉落系统
- 平衡游戏经济

**位置**: `.trae/skills/godot-economy-system/`

---

### 3. godot-game-loop-collection ⭐⭐⭐
**收集游戏循环 - 适用于收集类目标**

**包含功能**:
- 📦 收集任务框架
- 🎯 进度追踪系统
- ✨ 视觉效果和反馈
- 💾 存档和进度保存

**何时使用**:
- 实现收集任务
- 创建寻宝游戏
- 设计"找到所有 X"目标

**位置**: `.trae/skills/godot-game-loop-collection/`

---

## 与项目的匹配度

根据你的项目「大金融家」(BigInvestor)，这些技能非常匹配：

### ✅ godot-master
项目中的所有系统（地图、玩家移动、银行、股票）都可以从中获益

### ✅ godot-economy-system
**高匹配度** - 项目包含：
- 💰 货币系统（10,000 金币初始）
- 🏦 银行系统（存款、贷款、利率）
- 📈 动态地价系统
- 💹 股票交易系统
- 📊 通货膨胀机制

### ✅ godot-game-loop-collection
**中匹配度** - 项目可能有：
- 🎯 收集成就系统（未来扩展）
- 📜 卡片收集

---

## 使用方法

在 Trae IDE 中，这些 skills 会自动加载。当你提到相关任务时，AI 会自动使用对应的技能知识。

### 建议的触发词

**godot-master**:
- "架构设计"
- "性能优化"
- "重构代码"

**godot-economy-system**:
- "银行系统"
- "货币管理"
- "商店"
- "股票"
- "通货膨胀"

**godot-game-loop-collection**:
- "收集任务"
- "成就系统"
- "物品获取"

---

## 扩展安装（可选）

如果需要更多技能，可以：

1. **克隆完整仓库**:
```bash
cd .trae/skills
git clone https://github.com/thedivergentai/gd-agentic-skills.git
```

2. **手动选择特定技能**:
根据需要选择以下技能：
- `godot-autoload-architecture` - 自动加载架构
- `godot-save-load-systems` - 存档系统
- `godot-dialogue-system` - 对话系统
- `godot-inventory-system` - 背包系统

---

## 维护说明

这些 skills 来自 [GD Agentic Skills](https://github.com/thedivergentai/gd-agentic-skills)。

建议定期检查更新以获取最新的 Godot 4.x 最佳实践。

---

**安装日期**: 2026-04-19
**项目**: BigInvestor - 大金融家
**引擎**: Godot 4.3
